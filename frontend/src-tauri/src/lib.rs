use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::{
    atomic::{AtomicBool, Ordering},
    Mutex,
};
mod process_owner;
use process_owner::OwnedProcess;

#[doc(hidden)]
pub use process_owner::bootstrap_exit_code;
use tauri::Manager;

#[derive(Debug, Default, Deserialize, Serialize)]
struct Preferences {
    #[serde(default)]
    assistant_display_names: HashMap<String, String>,
    #[serde(default)]
    model_provider: ModelProviderPreferences,
    /// 用户可配置的模型上下文窗口（provider → window tokens）；由 sidecar 启动时注入
    /// NOVEL_CONTEXT_WINDOW_OVERRIDES，供安全点自动维护的压力阈值判定使用（不写死在代码里）。
    #[serde(default)]
    context_windows: HashMap<String, u32>,
}

#[derive(Debug, Clone, Default, Deserialize, Serialize)]
struct ModelProviderPreferences {
    #[serde(default)]
    selected_provider: Option<String>,
    #[serde(default)]
    providers: HashMap<String, ModelProviderPreference>,
}

#[derive(Debug, Clone, Default, Deserialize, Serialize)]
struct ModelProviderPreference {
    #[serde(default)]
    model: Option<String>,
    #[serde(default)]
    endpoint: Option<String>,
    #[serde(default)]
    thinking: Option<String>,
    #[serde(default)]
    reasoning_effort: Option<String>,
}

/// Provider API keys，存放在与 preferences.json 同目录、但独立的受限文件里。
///
/// 这是一个单用户本机桌面工具：密钥是用户自己的 provider key，存在用户自己的机器上。
/// 我们用一个权限 0600 的本地文件持久化，而不是 macOS Keychain——Keychain 在本场景下
/// 几乎不增加安全收益（真实风险是泄进 git/日志/备份，靠 .gitignore + 不打日志解决），
/// 却带来手写 FFI、仅 macOS、依赖稳定代码签名、每次启动弹密码等沉重成本。
/// 决策与威胁模型见 docs/design/acceptance/system/SU-01-model-provider.md。
#[derive(Default, Deserialize, Serialize)]
struct ProviderSecrets {
    #[serde(default)]
    api_keys: HashMap<String, String>,
}

#[derive(Default, Deserialize)]
#[serde(rename_all = "camelCase")]
struct SetModelProviderSettingsInput {
    provider: String,
    model: Option<String>,
    endpoint: Option<String>,
    api_key: Option<String>,
    #[serde(default)]
    clear_api_key: bool,
}

#[derive(Debug, Serialize)]
struct ModelProviderSettings {
    selected_provider: Option<String>,
    providers: HashMap<String, ModelProviderPreferenceStatus>,
}

#[derive(Debug, Serialize)]
struct ModelProviderPreferenceStatus {
    model: Option<String>,
    endpoint: Option<String>,
    thinking: Option<String>,
    reasoning_effort: Option<String>,
    api_key_configured: bool,
}

const MAX_ASSISTANT_DISPLAY_NAME_LENGTH: usize = 20;
const MAX_DESKTOP_PROFILE_LENGTH: usize = 40;
// Keep the native persistence boundary aligned with the runtime Gateway registry.
const MODEL_PROVIDER_IDS: [&str; 12] = [
    "lmstudio",
    "splash",
    "strata",
    "anthropic",
    "deepseek",
    "openai",
    "openai_subscription",
    "minimax",
    "minimax_cn",
    "zhipu",
    "kimi",
    "gemini",
];
const DESKTOP_PROFILE_ENV: &str = "AI_NOVEL_DESKTOP_PROFILE";
const PROVIDER_SECRETS_FILE: &str = "provider-secrets.json";

fn profiled_config_dir(app: &tauri::AppHandle) -> Result<PathBuf, String> {
    let mut dir = app
        .path()
        .app_config_dir()
        .map_err(|error| format!("failed to resolve app config dir: {error}"))?;

    if let Some(profile) = desktop_profile()? {
        dir = dir.join("profiles").join(profile);
    }

    std::fs::create_dir_all(&dir)
        .map_err(|error| format!("failed to create app config dir: {error}"))?;

    Ok(dir)
}

fn preferences_path(app: &tauri::AppHandle) -> Result<PathBuf, String> {
    Ok(profiled_config_dir(app)?.join("preferences.json"))
}

/// 把用户配置的 provider → window 渲染为 sidecar env 格式（provider:window 逗号分隔）。
/// 只注入现役供应商的正数窗口；按 provider 排序保证确定性；空映射返回 None。
fn render_context_window_overrides(windows: &HashMap<String, u32>) -> Option<String> {
    let mut entries: Vec<(&String, &u32)> = windows
        .iter()
        .filter(|(provider, window)| {
            MODEL_PROVIDER_IDS.contains(&provider.as_str()) && **window > 0
        })
        .collect();
    entries.sort_by(|left, right| left.0.cmp(right.0));

    if entries.is_empty() {
        return None;
    }

    Some(
        entries
            .iter()
            .map(|(provider, window)| format!("{provider}:{window}"))
            .collect::<Vec<_>>()
            .join(","),
    )
}

// B85 / desktop §6.1: all Preferences commands share this in-process RMW owner.
// This is not a cross-process lock or a transaction with provider-secrets.json.
static PREFERENCES_LOCK: Mutex<()> = Mutex::new(());
static PREFERENCE_TEMP_ID: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);

fn preference_metadata(path: &Path) -> Result<Option<std::fs::Metadata>, String> {
    match std::fs::symlink_metadata(path) {
        Ok(metadata) if metadata.file_type().is_file() => Ok(Some(metadata)),
        Ok(_) => Err("preferences must be a regular file, not a symlink".into()),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => Ok(None),
        Err(error) => Err(format!("failed to inspect preferences: {error}")),
    }
}

fn read_preference_value(path: &Path) -> Result<serde_json::Value, String> {
    if preference_metadata(path)?.is_none() {
        return Ok(serde_json::json!({}));
    }
    let bytes = std::fs::read(path).map_err(|e| format!("failed to read preferences: {e}"))?;
    let value: serde_json::Value =
        serde_json::from_slice(&bytes).map_err(|e| format!("failed to parse preferences: {e}"))?;
    if !value.is_object() {
        return Err("preferences must be an object".into());
    }
    // Validate known fields without reserializing the typed projection: unknown nested fields survive.
    serde_json::from_value::<Preferences>(value.clone())
        .map_err(|e| format!("invalid preferences: {e}"))?;
    Ok(value)
}

fn read_preferences_at(path: &Path) -> Result<Preferences, String> {
    let _guard = PREFERENCES_LOCK.lock().map_err(|e| e.to_string())?;
    serde_json::from_value(read_preference_value(path)?).map_err(|e| e.to_string())
}

fn read_preferences(app: &tauri::AppHandle) -> Result<Preferences, String> {
    read_preferences_at(&preferences_path(app)?)
}

// Atomic visibility of a complete file, not a power-loss transaction or external-editor coordination.
fn writable_settings_file(path: &Path) -> Result<Option<std::fs::Metadata>, String> {
    let metadata = preference_metadata(path)?;
    if metadata
        .as_ref()
        .is_some_and(|m| m.permissions().readonly())
    {
        return Err("settings file is read-only".into());
    }
    Ok(metadata)
}

fn write_settings_bytes(path: &Path, bytes: &[u8], secret: bool) -> Result<(), String> {
    use std::io::Write;
    let metadata = writable_settings_file(path)?;
    let parent = path.parent().ok_or("settings parent missing")?;
    let id = PREFERENCE_TEMP_ID.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
    let temp = parent.join(format!(".preferences-{}-{id}.tmp", std::process::id()));
    let mut options = std::fs::OpenOptions::new();
    options.write(true).create_new(true);
    #[cfg(unix)]
    {
        use std::os::unix::fs::OpenOptionsExt;
        options.mode(0o600);
    }
    let mut file = options
        .open(&temp)
        .map_err(|e| format!("failed to stage settings: {e}"))?;
    let result = (|| {
        file.write_all(bytes)
            .map_err(|e| format!("failed to write settings: {e}"))?;
        if secret {
            restrict_secret_file_permissions(&temp)?;
        } else if let Some(metadata) = metadata {
            file.set_permissions(metadata.permissions())
                .map_err(|e| format!("failed to preserve settings permissions: {e}"))?;
        }
        file.sync_all()
            .map_err(|e| format!("failed to sync settings: {e}"))?;
        drop(file);
        writable_settings_file(path)?;
        std::fs::rename(&temp, path).map_err(|e| format!("failed to replace settings: {e}"))
    })();
    if result.is_err() {
        let _ = std::fs::remove_file(&temp);
    }
    result
}

fn write_preference_value(path: &Path, value: &serde_json::Value) -> Result<(), String> {
    let bytes = serde_json::to_vec_pretty(value).map_err(|e| e.to_string())?;
    write_settings_bytes(path, &bytes, false)
}

fn update_preferences_at(
    path: &Path,
    patch: impl FnOnce(&mut serde_json::Value) -> Result<(), String>,
) -> Result<Preferences, String> {
    let _guard = PREFERENCES_LOCK.lock().map_err(|e| e.to_string())?;
    let mut value = read_preference_value(path)?;
    patch(&mut value)?;
    let preferences = serde_json::from_value(value.clone())
        .map_err(|e| format!("invalid preferences update: {e}"))?;
    write_preference_value(path, &value)?;
    Ok(preferences)
}

fn preference_object<'a>(
    value: &'a mut serde_json::Value,
    key: &str,
) -> Result<&'a mut serde_json::Map<String, serde_json::Value>, String> {
    let object = value
        .as_object_mut()
        .ok_or("preferences must be an object")?;
    object
        .entry(key)
        .or_insert_with(|| serde_json::json!({}))
        .as_object_mut()
        .ok_or_else(|| format!("invalid preferences object: {key}"))
}

#[derive(Debug, Serialize)]
struct SavedModelContextWindow {
    provider: String,
    saved_window: Option<u32>,
}

fn saved_context_window_at(
    path: &Path,
    provider: String,
) -> Result<SavedModelContextWindow, String> {
    let provider = normalize_provider_id(provider)?;
    let preferences = read_preferences_at(path)?;
    let saved_window = preferences.context_windows.get(&provider).copied();
    if saved_window == Some(0) {
        return Err("saved context window must be positive; preferences were not modified".into());
    }
    Ok(SavedModelContextWindow {
        saved_window,
        provider,
    })
}

fn set_context_window_at(
    path: &Path,
    provider: String,
    window: serde_json::Value,
) -> Result<SavedModelContextWindow, String> {
    let provider = normalize_provider_id(provider)?;
    let saved_window = if window.is_null() {
        None
    } else {
        Some(
            window
                .as_u64()
                .filter(|value| *value > 0 && *value <= u32::MAX as u64)
                .ok_or("context window must be an integer between 1 and 4294967295, or null")?
                as u32,
        )
    };
    update_preferences_at(path, |value| {
        let windows = preference_object(value, "context_windows")?;
        match saved_window {
            Some(window) => {
                windows.insert(provider.clone(), serde_json::json!(window));
            }
            None => {
                windows.remove(&provider);
            }
        }
        Ok(())
    })?;
    Ok(SavedModelContextWindow {
        provider,
        saved_window,
    })
}

#[tauri::command]
fn get_model_context_window(
    app: tauri::AppHandle,
    provider: String,
) -> Result<SavedModelContextWindow, String> {
    saved_context_window_at(&preferences_path(&app)?, provider)
}

#[tauri::command]
fn set_model_context_window(
    app: tauri::AppHandle,
    provider: String,
    window: serde_json::Value,
) -> Result<SavedModelContextWindow, String> {
    set_context_window_at(&preferences_path(&app)?, provider, window)
}

// ADR-0027：不可变的待投递消息按作品/会话/身份独立保存，崩溃或刷新不丢原文。
static OUTBOX_LOCK: Mutex<()> = Mutex::new(());

fn submission_component(value: &str) -> Result<&str, String> {
    if value.is_empty()
        || value.len() > 128
        || !value
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
    {
        return Err("invalid message scope or identity".into());
    }
    Ok(value)
}

// 未发送的审稿手记与投递箱分开。只读写当前桌面配置下的作品文件，绝不自动投递。
fn composer_path(app: &tauri::AppHandle, work_id: &str) -> Result<PathBuf, String> {
    Ok(profiled_config_dir(app)?.join(format!("composer-{}.json", submission_component(work_id)?)))
}

#[tauri::command]
fn read_composer_drafts(
    app: tauri::AppHandle,
    work_id: String,
) -> Result<Option<serde_json::Value>, String> {
    let path = composer_path(&app, &work_id)?;
    if preference_metadata(&path)?.is_none() {
        return Ok(None);
    }
    let bytes = std::fs::read(path).map_err(|e| e.to_string())?;
    serde_json::from_slice(&bytes)
        .map(Some)
        .map_err(|e| e.to_string())
}

#[tauri::command]
fn save_composer_drafts(
    app: tauri::AppHandle,
    work_id: String,
    notes: serde_json::Value,
) -> Result<(), String> {
    let path = composer_path(&app, &work_id)?;
    let bytes = serde_json::to_vec(&notes).map_err(|e| e.to_string())?;
    write_settings_bytes(&path, &bytes, true)
}

fn submission_dir(
    app: &tauri::AppHandle,
    work_id: &str,
    session_id: &str,
) -> Result<PathBuf, String> {
    Ok(profiled_config_dir(app)?
        .join("message-outbox")
        .join(submission_component(work_id)?)
        .join(submission_component(session_id)?))
}

fn write_submission(dir: &Path, message: &serde_json::Value) -> Result<(), String> {
    use std::io::Write;

    let turn_id = submission_component(message["turn_id"].as_str().ok_or("missing turn_id")?)?;
    let path = dir.join(format!("{turn_id}.json"));
    if path.exists() {
        let mut previous: serde_json::Value =
            serde_json::from_str(&std::fs::read_to_string(&path).map_err(|e| e.to_string())?)
                .map_err(|e| e.to_string())?;
        let mut proposed = message.clone();
        for key in ["delivery_status", "rejection_reason"] {
            previous
                .as_object_mut()
                .ok_or("invalid stored message")?
                .remove(key);
            proposed
                .as_object_mut()
                .ok_or("invalid message")?
                .remove(key);
        }
        if previous != proposed {
            return Err("message identity conflict".into());
        }
        if message["delivery_status"] != "rejected" {
            return Ok(());
        }
    }
    std::fs::create_dir_all(dir).map_err(|e| e.to_string())?;
    let temporary = dir.join(format!("{turn_id}.tmp"));
    let contents = serde_json::to_vec(message).map_err(|e| e.to_string())?;
    // Windows 同步文件需要写权限。写入和同步使用同一句柄，关闭后再发布。
    let mut file = std::fs::File::create(&temporary).map_err(|e| e.to_string())?;
    restrict_secret_file_permissions(&temporary)?;
    file.write_all(&contents)
        .and_then(|()| file.sync_all())
        .map_err(|e| e.to_string())?;
    drop(file);
    std::fs::rename(&temporary, &path).map_err(|e| e.to_string())
}

#[tauri::command]
fn save_user_message(app: tauri::AppHandle, message: serde_json::Value) -> Result<(), String> {
    let _guard = OUTBOX_LOCK.lock().map_err(|e| e.to_string())?;
    let work = message["work_id"].as_str().ok_or("missing work_id")?;
    let session = message["session_id"].as_str().ok_or("missing session_id")?;
    if message["text"]
        .as_str()
        .map_or(true, |text| text.trim().is_empty())
    {
        return Err("empty message".into());
    }
    write_submission(&submission_dir(&app, work, session)?, &message)
}

#[tauri::command]
fn list_user_messages(
    app: tauri::AppHandle,
    work_id: String,
    session_id: String,
) -> Result<Vec<serde_json::Value>, String> {
    let _guard = OUTBOX_LOCK.lock().map_err(|e| e.to_string())?;
    let dir = submission_dir(&app, &work_id, &session_id)?;
    if !dir.exists() {
        return Ok(vec![]);
    }
    let mut messages = vec![];
    for entry in std::fs::read_dir(dir).map_err(|e| e.to_string())? {
        let path = entry.map_err(|e| e.to_string())?.path();
        if path.extension().is_some_and(|ext| ext == "json") {
            messages.push(
                serde_json::from_str(&std::fs::read_to_string(path).map_err(|e| e.to_string())?)
                    .map_err(|e| e.to_string())?,
            );
        }
    }
    Ok(messages)
}

#[tauri::command]
fn remove_user_message(
    app: tauri::AppHandle,
    work_id: String,
    session_id: String,
    turn_id: String,
) -> Result<(), String> {
    let _guard = OUTBOX_LOCK.lock().map_err(|e| e.to_string())?;
    let path = submission_dir(&app, &work_id, &session_id)?
        .join(format!("{}.json", submission_component(&turn_id)?));
    match std::fs::remove_file(path) {
        Ok(()) => Ok(()),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(()),
        Err(e) => Err(e.to_string()),
    }
}

#[tauri::command]
fn get_assistant_display_name(
    app: tauri::AppHandle,
    work_id: String,
) -> Result<Option<String>, String> {
    let work_id = normalize_work_id(work_id)?;
    Ok(read_preferences(&app)?
        .assistant_display_names
        .get(&work_id)
        .cloned())
}

#[tauri::command]
fn set_assistant_display_name(
    app: tauri::AppHandle,
    work_id: String,
    display_name: String,
) -> Result<Option<String>, String> {
    let work_id = normalize_work_id(work_id)?;
    let display_name = normalize_assistant_display_name(&display_name);
    update_preferences_at(&preferences_path(&app)?, |value| {
        let names = preference_object(value, "assistant_display_names")?;
        match &display_name {
            Some(name) => {
                names.insert(work_id.clone(), serde_json::json!(name));
            }
            None => {
                names.remove(&work_id);
            }
        }
        Ok(())
    })?;
    Ok(display_name)
}

#[tauri::command]
fn get_model_provider_settings(app: tauri::AppHandle) -> Result<ModelProviderSettings, String> {
    let _guard = PREFERENCES_LOCK.lock().map_err(|e| e.to_string())?;
    let preferences: Preferences =
        serde_json::from_value(read_preference_value(&preferences_path(&app)?)?)
            .map_err(|e| e.to_string())?;
    let secrets = read_provider_secrets_at(&provider_secrets_path(&app)?)?;
    Ok(settings_with_key_state(
        &preferences.model_provider,
        &secrets,
    ))
}

#[tauri::command]
fn set_model_provider_settings(
    app: tauri::AppHandle,
    input: SetModelProviderSettingsInput,
) -> Result<(), String> {
    set_provider_preferences_at(&preferences_path(&app)?, input)
}

// Only the visible editor's admitted fields are written. Other provider
// preferences and B85 windows remain in the original shared document.
// This is one in-process update, not a power-loss transaction over two files.
fn set_provider_preferences_at(
    path: &Path,
    input: SetModelProviderSettingsInput,
) -> Result<(), String> {
    let provider = normalize_provider_id(input.provider)?;
    let api_key = normalize_optional_text(input.api_key);
    if input.clear_api_key && api_key.is_some() {
        return Err("cannot set and clear the same provider key".into());
    }

    let _guard = PREFERENCES_LOCK.lock().map_err(|e| e.to_string())?;
    let mut value = read_preference_value(path)?;
    writable_settings_file(path)?;
    let settings = preference_object(&mut value, "model_provider")?;
    settings.insert("selected_provider".into(), serde_json::json!(provider));
    let providers = settings
        .entry("providers")
        .or_insert_with(|| serde_json::json!({}));
    let current = preference_object(providers, &provider)?;
    current.insert(
        "model".into(),
        serde_json::json!(normalize_optional_text(input.model)),
    );
    current.insert(
        "endpoint".into(),
        serde_json::json!(normalize_optional_text(input.endpoint)),
    );
    serde_json::from_value::<Preferences>(value.clone())
        .map_err(|e| format!("invalid preferences update: {e}"))?;

    if !input.clear_api_key && api_key.is_none() {
        return write_preference_value(path, &value);
    }

    let secret_path = path.with_file_name(PROVIDER_SECRETS_FILE);
    let original = if writable_settings_file(&secret_path)?.is_some() {
        Some(std::fs::read(&secret_path).map_err(|_| "failed to read provider secrets")?)
    } else {
        None
    };
    let mut secrets = decode_provider_secrets(original.as_deref())?;
    let changed = if input.clear_api_key {
        secrets.api_keys.remove(&provider).is_some()
    } else if let Some(key) = api_key {
        if secrets.api_keys.get(&provider) == Some(&key) {
            false
        } else {
            secrets.api_keys.insert(provider, key);
            true
        }
    } else {
        false
    };

    if changed {
        write_provider_secrets_at(&secret_path, &secrets)?;
    }
    if let Err(error) = write_preference_value(path, &value) {
        if changed {
            let rollback = match original {
                Some(bytes) => write_settings_bytes(&secret_path, &bytes, true),
                None => std::fs::remove_file(&secret_path).map_err(|e| e.to_string()),
            };
            if rollback.is_err() {
                return Err(
                    "preferences save failed; provider secret restoration could not be confirmed"
                        .into(),
                );
            }
        }
        return Err(error);
    }
    Ok(())
}

#[tauri::command]
fn get_model_provider_api_key(
    app: tauri::AppHandle,
    provider: String,
) -> Result<Option<String>, String> {
    let provider = normalize_provider_id(provider)?;
    let _guard = PREFERENCES_LOCK.lock().map_err(|e| e.to_string())?;
    let secrets = read_provider_secrets_at(&provider_secrets_path(&app)?)?;
    Ok(secrets
        .api_keys
        .get(&provider)
        .filter(|key| !key.is_empty())
        .cloned())
}

fn normalize_work_id(work_id: String) -> Result<String, String> {
    let trimmed = work_id.trim();
    if trimmed.is_empty() || trimmed == "lobby" {
        return Err("work id must be a real work id".into());
    }

    Ok(trimmed.to_string())
}

fn normalize_assistant_display_name(display_name: &str) -> Option<String> {
    let trimmed = display_name.trim();
    if trimmed.is_empty() {
        return None;
    }

    Some(
        trimmed
            .chars()
            .take(MAX_ASSISTANT_DISPLAY_NAME_LENGTH)
            .collect(),
    )
}

fn normalize_provider_id(provider: String) -> Result<String, String> {
    let trimmed = provider.trim();

    if MODEL_PROVIDER_IDS.contains(&trimmed) {
        Ok(trimmed.to_string())
    } else {
        Err("unknown provider".into())
    }
}

fn desktop_profile() -> Result<Option<String>, String> {
    match std::env::var(DESKTOP_PROFILE_ENV) {
        Ok(value) => normalize_desktop_profile(&value),
        Err(std::env::VarError::NotPresent) => {
            if cfg!(debug_assertions) {
                Ok(Some("dev".into()))
            } else {
                Ok(None)
            }
        }
        Err(error) => Err(format!("failed to read desktop profile: {error}")),
    }
}

fn normalize_desktop_profile(value: &str) -> Result<Option<String>, String> {
    let trimmed = value.trim();

    if trimmed.is_empty() {
        return Ok(None);
    }

    let valid = trimmed.len() <= MAX_DESKTOP_PROFILE_LENGTH
        && trimmed
            .chars()
            .all(|ch| ch.is_ascii_alphanumeric() || ch == '-' || ch == '_');

    if valid {
        Ok(Some(trimmed.to_string()))
    } else {
        Err("desktop profile must use only ASCII letters, numbers, '-' or '_'".into())
    }
}

fn normalize_optional_text(value: Option<String>) -> Option<String> {
    let trimmed = value?.trim().to_string();
    if trimmed.is_empty() {
        None
    } else {
        Some(trimmed)
    }
}

fn settings_with_key_state(
    preferences: &ModelProviderPreferences,
    secrets: &ProviderSecrets,
) -> ModelProviderSettings {
    let mut providers = HashMap::new();

    for provider in MODEL_PROVIDER_IDS {
        let stored = preferences
            .providers
            .get(provider)
            .cloned()
            .unwrap_or_default();
        providers.insert(
            provider.to_string(),
            ModelProviderPreferenceStatus {
                model: stored.model,
                endpoint: stored.endpoint,
                thinking: stored.thinking,
                reasoning_effort: stored.reasoning_effort,
                api_key_configured: provider_secret_present(secrets, provider),
            },
        );
    }

    ModelProviderSettings {
        selected_provider: preferences.model_provider_selected(),
        providers,
    }
}

trait ModelProviderSelection {
    fn model_provider_selected(&self) -> Option<String>;
}

impl ModelProviderSelection for ModelProviderPreferences {
    fn model_provider_selected(&self) -> Option<String> {
        self.selected_provider
            .as_deref()
            .filter(|provider| MODEL_PROVIDER_IDS.contains(provider))
            .map(ToString::to_string)
    }
}

// ── provider API key 本地文件存储（替代 macOS Keychain）──────────────────

fn provider_secrets_path(app: &tauri::AppHandle) -> Result<PathBuf, String> {
    Ok(profiled_config_dir(app)?.join(PROVIDER_SECRETS_FILE))
}

fn decode_provider_secrets(bytes: Option<&[u8]>) -> Result<ProviderSecrets, String> {
    match bytes {
        None => Ok(ProviderSecrets::default()),
        Some(bytes) if bytes.iter().all(|byte| byte.is_ascii_whitespace()) => {
            Ok(ProviderSecrets::default())
        }
        Some(bytes) => {
            serde_json::from_slice(bytes).map_err(|_| "failed to parse provider secrets".into())
        }
    }
}

fn read_provider_secrets_at(path: &Path) -> Result<ProviderSecrets, String> {
    if preference_metadata(path)?.is_none() {
        return decode_provider_secrets(None);
    }
    let bytes = std::fs::read(path).map_err(|_| "failed to read provider secrets")?;
    decode_provider_secrets(Some(&bytes))
}

fn write_provider_secrets_at(path: &Path, secrets: &ProviderSecrets) -> Result<(), String> {
    let bytes =
        serde_json::to_vec_pretty(secrets).map_err(|_| "failed to encode provider secrets")?;
    write_settings_bytes(path, &bytes, true)
}

fn provider_secret_present(secrets: &ProviderSecrets, provider: &str) -> bool {
    secrets
        .api_keys
        .get(provider)
        .map(|value| !value.is_empty())
        .unwrap_or(false)
}

#[cfg(unix)]
fn restrict_secret_file_permissions(path: &Path) -> Result<(), String> {
    use std::os::unix::fs::PermissionsExt;

    std::fs::set_permissions(path, std::fs::Permissions::from_mode(0o600))
        .map_err(|error| format!("failed to restrict provider secrets permissions: {error}"))
}

#[cfg(not(unix))]
fn restrict_secret_file_permissions(_path: &Path) -> Result<(), String> {
    Ok(())
}

// ── Phoenix sidecar 后端进程管理 ───────────────────────────────────────────
//
// 打包后端是一个完整的 Mix release（目录树，非单文件），随应用以 Tauri resource
// 形式分发。首启时把它从只读 bundle 拷到可写的用户数据目录并补可执行位，再以
// 子进程方式 `bin/sidecar start` 拉起；应用退出时杀掉该子进程。
// 端口 / 数据目录与 config/runtime.exs、tauri.conf.json CSP 对齐。
// 详见 docs/design/tech-stack/05-desktop.md。

const SIDECAR_PORT: &str = "4658";

struct SidecarChild {
    closing: AtomicBool,
    owner: Mutex<Option<SidecarRuntime>>,
}

struct SidecarRuntime {
    process: OwnedProcess,
    // Same application data root and fixed port: lock is held through child exit.
    _lock: std::fs::File,
}

fn acquire_sidecar_lock(data_root: &Path) -> Result<std::fs::File, String> {
    std::fs::create_dir_all(data_root)
        .map_err(|error| format!("failed to create application data directory: {error}"))?;
    let file = std::fs::OpenOptions::new()
        .read(true)
        .write(true)
        .create(true)
        .truncate(false)
        .open(data_root.join("sidecar.lock"))
        .map_err(|error| format!("failed to open sidecar owner lock: {error}"))?;
    file.try_lock()
        .map_err(|error| format!("sidecar owner lock unavailable: {error}"))?;
    Ok(file)
}

// 桌面启动状态：author-visible 失败分类只暴露有限状态词，不把原始错误/路径塞进 UI。
struct SidecarStatus(Mutex<String>);

fn set_sidecar_status(app: &tauri::AppHandle, value: &str) {
    if let Some(state) = app.try_state::<SidecarStatus>() {
        if let Ok(mut guard) = state.0.lock() {
            *guard = value.to_string();
        }
    }
}

#[tauri::command]
fn get_sidecar_startup_status(app: tauri::AppHandle) -> String {
    app.try_state::<SidecarStatus>()
        .and_then(|state| state.0.lock().ok().map(|guard| guard.clone()))
        .unwrap_or_else(|| "unknown".to_string())
}

fn profiled_data_dir(app: &tauri::AppHandle) -> Result<PathBuf, String> {
    let mut dir = app
        .path()
        .app_data_dir()
        .map_err(|error| format!("failed to resolve app data dir: {error}"))?;

    if let Some(profile) = desktop_profile()? {
        dir = dir.join("profiles").join(profile);
    }

    std::fs::create_dir_all(&dir)
        .map_err(|error| format!("failed to create app data dir: {error}"))?;

    Ok(dir)
}

fn sidecar_bin_path(install_dir: &Path) -> PathBuf {
    if cfg!(windows) {
        install_dir.join("bin").join("sidecar.bat")
    } else {
        install_dir.join("bin").join("sidecar")
    }
}

// Only an installed copy matching the actual bundled archive may be reused.
// Use one install directory per profile, not one directory per version/hash.
fn sidecar_archive_digest(archive: &Path) -> Result<String, String> {
    use sha2::{Digest, Sha256};
    use std::io::Read;
    let mut file = std::fs::File::open(archive)
        .map_err(|error| format!("failed to open sidecar archive: {error}"))?;
    let mut digest = Sha256::new();
    let mut buffer = [0_u8; 64 * 1024];
    loop {
        let count = file
            .read(&mut buffer)
            .map_err(|error| format!("failed to hash sidecar archive: {error}"))?;
        if count == 0 {
            break;
        }
        digest.update(&buffer[..count]);
    }
    Ok(format!("{:x}", digest.finalize()))
}

fn sidecar_install_complete(install_dir: &Path, digest: &str) -> bool {
    sidecar_bin_path(install_dir).is_file()
        && std::fs::read_to_string(install_dir.join(".install-complete"))
            .is_ok_and(|marker| marker == digest)
}

fn ensure_sidecar_installed(app: &tauri::AppHandle) -> Result<PathBuf, String> {
    let resource_dir = app
        .path()
        .resource_dir()
        .map_err(|error| format!("failed to resolve resource dir: {error}"))?;

    let install_dir = profiled_data_dir(app)?.join("runtime").join("sidecar");

    // Tauri 资源放置位置随映射写法不同（Resources/ 或 Resources/resources/），两处都探。
    let archive = ["sidecar.tar.gz", "resources/sidecar.tar.gz"]
        .iter()
        .map(|rel| resource_dir.join(rel))
        .find(|candidate| candidate.exists())
        .ok_or_else(|| {
            format!(
                "sidecar archive not bundled under {}",
                resource_dir.display()
            )
        })?;

    install_sidecar_archive(&archive, &install_dir)?;
    Ok(install_dir)
}

fn install_sidecar_archive(archive: &Path, install_dir: &Path) -> Result<(), String> {
    let digest = sidecar_archive_digest(archive)?;
    let staging_dir = install_dir.with_file_name("sidecar.staging");

    let remove_owned_dir = |dir: &Path| match std::fs::remove_dir_all(dir) {
        Ok(()) => Ok(()),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => Ok(()),
        Err(error) => Err(format!("failed to remove {}: {error}", dir.display())),
    };

    // The caller holds the runtime lock. Reclaim abandoned staging even on reuse.
    remove_owned_dir(&staging_dir)?;
    if sidecar_install_complete(install_dir, &digest) {
        return Ok(());
    }
    let result = (|| {
        std::fs::create_dir_all(&staging_dir)
            .map_err(|error| format!("failed to create {}: {error}", staging_dir.display()))?;
        let status = Command::new("tar")
            .arg("-xzf")
            .arg(archive)
            .arg("-C")
            .arg(&staging_dir)
            .status()
            .map_err(|error| format!("failed to run tar: {error}"))?;

        if !status.success() {
            return Err(format!("tar extraction failed with status {status}"));
        }
        if !sidecar_bin_path(&staging_dir).is_file() {
            return Err("sidecar archive missing executable".into());
        }

        // 在临时目录完成 marker 后才替换正式目录；失败不会留下可被复用的半成品。
        std::fs::write(staging_dir.join(".install-complete"), &digest)
            .map_err(|error| format!("failed to write sidecar install marker: {error}"))?;
        remove_owned_dir(install_dir)?;
        std::fs::rename(&staging_dir, install_dir).map_err(|error| {
            format!(
                "failed to activate sidecar install {}: {error}",
                install_dir.display()
            )
        })
    })();

    match result {
        Ok(()) => Ok(()),
        Err(error) => match remove_owned_dir(&staging_dir) {
            Ok(()) => Err(error),
            Err(cleanup) => Err(format!("{error}; staging cleanup failed: {cleanup}")),
        },
    }
}

// Normal release connections never implicitly create a database. First-use
// initialization is a separate author-visible action; engineering profiles
// require an existing approved resource rather than a product prompt.
fn validate_local_database_path(db: &Path) -> Result<(), String> {
    let physical = db
        .to_str()
        .ok_or_else(|| "database path must be valid UTF-8".to_string())?;
    if physical
        .chars()
        .any(|c| matches!(c, '?' | '#' | '%' | '\0'))
    {
        return Err("database path contains unsupported URI delimiters".into());
    }
    if !db.is_absolute() {
        return Err("database requires an absolute local filesystem path".into());
    }
    #[cfg(windows)]
    {
        use std::path::{Component, Prefix};
        if !matches!(db.components().next(), Some(Component::Prefix(p)) if matches!(p.kind(), Prefix::Disk(_)))
        {
            return Err("database requires a local Windows drive; UNC is not supported".into());
        }
    }
    #[cfg(unix)]
    if physical.starts_with("//") {
        return Err("database requires an absolute local filesystem path".into());
    }
    Ok(())
}

fn ensure_user_database(app: &tauri::AppHandle, data_dir: &Path) -> Result<(), String> {
    let db = data_dir.join("ai_novel_studio.db");
    validate_local_database_path(&db)?;
    match std::fs::symlink_metadata(&db) {
        Ok(metadata) if metadata.file_type().is_file() => return Ok(()),
        Ok(_) => return Err(format!("invalid database resource: {}", db.display())),
        Err(error) if error.kind() != std::io::ErrorKind::NotFound => {
            return Err(format!("cannot inspect database: {error}"));
        }
        Err(_) => {}
    }

    use tauri_plugin_dialog::{DialogExt, MessageDialogButtons};
    let approved = app
        .dialog()
        .message(format!(
            "首次使用需要创建本地作品数据库：\n{}\n是否初始化工作区？",
            db.display()
        ))
        .title("创建本地工作区")
        .buttons(MessageDialogButtons::OkCancel)
        .blocking_show();
    if !approved {
        return Err("author declined initial database creation".into());
    }

    std::fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&db)
        .map_err(|error| format!("cannot initialize database {}: {error}", db.display()))?;
    Ok(())
}

fn spawn_sidecar(app: &tauri::AppHandle) -> Result<(), String> {
    // Reject a duplicate before creating data, truncating logs or replacing runtime files.
    let port: u16 = SIDECAR_PORT.parse().expect("valid sidecar port");
    let addr = std::net::SocketAddr::from(([127, 0, 0, 1], port));
    if std::net::TcpStream::connect_timeout(&addr, std::time::Duration::from_millis(200)).is_ok() {
        return Err(format!("sidecar port {port} is already occupied"));
    }
    let data_root = app
        .path()
        .app_data_dir()
        .map_err(|error| format!("failed to resolve application data directory: {error}"))?;
    let runtime_lock = acquire_sidecar_lock(&data_root)?;
    let data_dir = profiled_data_dir(app)?;
    ensure_user_database(app, &data_dir)?;
    let install_dir = ensure_sidecar_installed(app)?;
    let bin = sidecar_bin_path(&install_dir);

    // sidecar 输出落到数据目录日志文件——GUI（LaunchServices）启动时 stderr
    // 无处可去，否则后端启动失败将完全不可见。
    let log_dir = data_dir.join("log");
    std::fs::create_dir_all(&log_dir)
        .map_err(|error| format!("failed to create sidecar log dir: {error}"))?;
    let log_path = log_dir.join("sidecar.out");
    let stdout = std::fs::File::create(&log_path)
        .map_err(|error| format!("failed to create sidecar log: {error}"))?;
    let stderr = stdout
        .try_clone()
        .map_err(|error| format!("failed to clone sidecar log handle: {error}"))?;

    // 用户系统配置的模型上下文窗口：从 preferences.json 读取（profile 隔离），
    // 渲染成 provider:window,... 注入 sidecar。坏偏好/缺省时保持代码默认表。
    let context_windows = read_preferences(app)
        .map(|preferences| preferences.context_windows)
        .unwrap_or_default();
    let window_overrides = render_context_window_overrides(&context_windows);

    // 本机单实例 sidecar，不需要 Erlang 分布式 / epmd。
    // cwd 设为可写数据目录：GUI（LaunchServices）启动时 cwd 是只读的 "/"，
    // 任何 cwd 相对路径写入都会 erofs 崩溃。
    // Register the owned process before waiting for readiness. A window closed
    // during startup must not leave the just-spawned backend outside ownership.
    let state = app.state::<SidecarChild>();
    {
        let mut slot = state.owner.lock().map_err(|error| error.to_string())?;
        if state.closing.load(Ordering::Acquire) || slot.is_some() {
            return Err("sidecar owner is closed or already occupied".into());
        }
        let child =
            OwnedProcess::spawn_parent_watched(bin.as_os_str(), &["start".into()], |command| {
                command
                    .current_dir(&data_dir)
                    .env("NOVEL_DATA_DIR", &data_dir)
                    .env("PHOENIX_PORT", SIDECAR_PORT)
                    .env("RELEASE_DISTRIBUTION", "none")
                    .stdin(Stdio::null())
                    .stdout(Stdio::from(stdout))
                    .stderr(Stdio::from(stderr));
                // Windows inherits its native PATH. Unix GUI launchers may omit
                // system utilities required by the Mix release shell script.
                #[cfg(unix)]
                {
                    let inherited = std::env::var_os("PATH").unwrap_or_default();
                    let paths = ["/usr/bin", "/bin", "/usr/sbin", "/sbin"]
                        .into_iter()
                        .map(PathBuf::from)
                        .chain(std::env::split_paths(&inherited));
                    if let Ok(path) = std::env::join_paths(paths) {
                        command.env("PATH", path);
                    }
                }
                if let Some(value) = window_overrides.as_deref() {
                    command.env("NOVEL_CONTEXT_WINDOW_OVERRIDES", value);
                }
            })
            .map_err(|error| format!("failed to spawn owned sidecar: {error}"))?;
        *slot = Some(SidecarRuntime {
            process: child,
            _lock: runtime_lock,
        });
    }

    let ready = wait_for_sidecar_port(port, std::time::Duration::from_secs(15));
    let mut slot = state.owner.lock().map_err(|error| error.to_string())?;
    if state.closing.load(Ordering::Acquire) {
        return Err("sidecar startup cancelled".into());
    }
    let child = slot
        .as_mut()
        .ok_or_else(|| "sidecar owner disappeared".to_string())?;
    let exited = child
        .process
        .try_wait()
        .map_err(|error| error.to_string())?
        .is_some();
    if ready.is_ok() && !exited {
        return Ok(());
    }
    let failure = if exited {
        "sidecar exited before ready".to_string()
    } else {
        ready.unwrap_err()
    };
    match child.process.stop() {
        Ok(()) => {
            slot.take();
            Err(failure)
        }
        Err(error) => Err(format!(
            "{failure}; process tree cleanup not confirmed: {error}"
        )),
    }
}

// CP1：就绪探测（端口可连接）——spawn 成功不代表 Phoenix 已完成迁移并开始监听。
// 只做 std TCP 探测，避免引入新依赖；早退/超时返回分类错误，由启动路径记录。
fn wait_for_sidecar_port(port: u16, timeout: std::time::Duration) -> Result<(), String> {
    let deadline = std::time::Instant::now() + timeout;
    let addr = std::net::SocketAddr::from(([127, 0, 0, 1], port));

    while std::time::Instant::now() < deadline {
        if std::net::TcpStream::connect_timeout(&addr, std::time::Duration::from_millis(200))
            .is_ok()
        {
            return Ok(());
        }
        std::thread::sleep(std::time::Duration::from_millis(200));
    }

    Err(format!(
        "sidecar port {port} was not ready within {}s",
        timeout.as_secs()
    ))
}

// Normal exit and startup failure use the same whole-tree ownership contract.
fn shutdown_sidecar(app: &tauri::AppHandle) {
    if let Some(state) = app.try_state::<SidecarChild>() {
        state.closing.store(true, Ordering::Release);
        if let Ok(mut guard) = state.owner.lock() {
            if let Some(child) = guard.as_mut() {
                match child.process.stop() {
                    Ok(()) => {
                        guard.take();
                    }
                    Err(error) => {
                        eprintln!("[sidecar] process tree cleanup not confirmed: {error}")
                    }
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn database_local_path_contract() {
        #[cfg(windows)]
        let valid = Path::new(r"C:\Users\作者\AppData\Roaming\Novel Studio\novel.db");
        #[cfg(unix)]
        let valid = Path::new("/home/作者/Novel Studio/novel.db");
        assert!(validate_local_database_path(valid).is_ok());
        assert!(validate_local_database_path(Path::new("relative.db")).is_err());

        #[cfg(windows)]
        {
            assert!(validate_local_database_path(Path::new(r"C:relative.db")).is_err());
            assert!(validate_local_database_path(Path::new(r"\\server\share\novel.db")).is_err());
            assert!(validate_local_database_path(Path::new(r"C:\A#B\novel.db")).is_err());
        }
        #[cfg(unix)]
        {
            assert!(validate_local_database_path(Path::new("//server/share/novel.db")).is_err());
            assert!(validate_local_database_path(Path::new("/home/A#B/novel.db")).is_err());
        }
    }

    /// 测试拥有的系统临时目录：作用域结束（含断言失败/panic 展开）时删除。
    /// 用 RAII 而非在断言后手动清理，避免失败路径越过清理语句。
    struct TempDir(PathBuf);

    impl TempDir {
        fn new(tag: &str) -> Self {
            let nanos = std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .expect("clock after epoch")
                .as_nanos();
            let dir =
                std::env::temp_dir().join(format!("ai-novel-{tag}-{}-{nanos}", std::process::id()));
            std::fs::create_dir_all(&dir).expect("create temp dir");
            Self(dir)
        }

        fn path(&self) -> &Path {
            &self.0
        }
    }

    impl Drop for TempDir {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.0);
        }
    }

    #[test]
    fn preference_patch_preserves_unknown_nested_fields() {
        let guard = TempDir::new("preferences-preserve");
        let path = guard.path().join("preferences.json");
        let original = serde_json::json!({
            "extension": {"future": [1, 2]},
            "model_provider": {"future": true, "providers": {
                "splash": {"endpoint": "http://example.invalid", "future": {"mode": 9}}
            }},
            "context_windows": {"strata": 32000}
        });
        std::fs::write(&path, original.to_string()).unwrap();
        update_preferences_at(&path, |value| {
            value["context_windows"]["splash"] = serde_json::json!(64000);
            Ok(())
        })
        .unwrap();
        let actual: serde_json::Value =
            serde_json::from_slice(&std::fs::read(&path).unwrap()).unwrap();
        assert_eq!(actual["extension"], original["extension"]);
        assert_eq!(actual["model_provider"], original["model_provider"]);
        set_provider_preferences_at(
            &path,
            SetModelProviderSettingsInput {
                provider: "splash".into(),
                endpoint: Some("http://new.invalid".into()),
                ..Default::default()
            },
        )
        .unwrap();
        let patched: serde_json::Value =
            serde_json::from_slice(&std::fs::read(&path).unwrap()).unwrap();
        assert_eq!(patched["model_provider"]["future"], true);
        assert_eq!(
            patched["model_provider"]["providers"]["splash"]["future"],
            serde_json::json!({"mode":9})
        );
        assert_eq!(
            patched["model_provider"]["providers"]["splash"]["endpoint"],
            "http://new.invalid"
        );
        assert_eq!(patched["context_windows"], actual["context_windows"]);

        assert_eq!(
            actual["context_windows"],
            serde_json::json!({"strata":32000,"splash":64000})
        );
    }

    #[test]
    fn context_window_patch_is_bounded_and_rejects_invalid_input() {
        let guard = TempDir::new("preferences-window");
        let path = guard.path().join("preferences.json");
        assert_eq!(
            saved_context_window_at(&path, "splash".into())
                .unwrap()
                .saved_window,
            None
        );
        for window in [serde_json::json!(1), serde_json::json!(u32::MAX)] {
            let result = set_context_window_at(&path, "splash".into(), window.clone()).unwrap();
            assert_eq!(
                serde_json::to_value(result).unwrap(),
                serde_json::json!({"provider":"splash","saved_window":window})
            );
        }
        let original = std::fs::read(&path).unwrap();
        for bad in [
            serde_json::json!(0),
            serde_json::json!(-1),
            serde_json::json!(1.5),
            serde_json::json!(4294967296u64),
            serde_json::json!("64000"),
            serde_json::json!(true),
        ] {
            assert!(set_context_window_at(&path, "splash".into(), bad).is_err());
            assert_eq!(std::fs::read(&path).unwrap(), original);
        }
        assert!(set_context_window_at(&path, "unknown".into(), serde_json::Value::Null).is_err());
        assert_eq!(std::fs::read(&path).unwrap(), original);
        set_context_window_at(&path, "strata".into(), serde_json::json!(32000)).unwrap();
        set_context_window_at(&path, "splash".into(), serde_json::Value::Null).unwrap();
        let value: serde_json::Value =
            serde_json::from_slice(&std::fs::read(&path).unwrap()).unwrap();
        assert_eq!(
            value["context_windows"],
            serde_json::json!({"strata":32000})
        );
    }

    #[test]
    fn persisted_zero_window_is_unreadable_not_missing_and_other_provider_patch_preserves_it() {
        let guard = TempDir::new("preferences-zero");
        let path = guard.path().join("preferences.json");
        let original = r#"{"context_windows":{"splash":0},"extension":{"keep":true}}"#;
        std::fs::write(&path, original).unwrap();
        assert!(saved_context_window_at(&path, "splash".into()).is_err());
        assert_eq!(std::fs::read_to_string(&path).unwrap(), original);
        assert_eq!(
            saved_context_window_at(&path, "strata".into())
                .unwrap()
                .saved_window,
            None
        );
        set_context_window_at(&path, "strata".into(), serde_json::json!(64000)).unwrap();
        let value: serde_json::Value =
            serde_json::from_slice(&std::fs::read(&path).unwrap()).unwrap();
        assert_eq!(
            value,
            serde_json::json!({"context_windows":{"splash":0,"strata":64000},"extension":{"keep":true}})
        );
        assert!(saved_context_window_at(&path, "splash".into()).is_err());
        assert_eq!(
            saved_context_window_at(&path, "strata".into())
                .unwrap()
                .saved_window,
            Some(64000)
        );
    }

    #[test]
    fn malformed_preferences_are_never_replaced() {
        let guard = TempDir::new("preferences-invalid");
        let path = guard.path().join("preferences.json");
        for invalid in [
            "",
            "{",
            "[]",
            "null",
            r#"{"context_windows":{"splash":"64000"}}"#,
        ] {
            std::fs::write(&path, invalid).unwrap();
            assert!(
                set_context_window_at(&path, "splash".into(), serde_json::json!(64000)).is_err()
            );
            assert_eq!(std::fs::read_to_string(&path).unwrap(), invalid);
        }
        std::fs::remove_file(&path).unwrap();
        std::fs::create_dir(&path).unwrap();
        assert!(set_context_window_at(&path, "splash".into(), serde_json::json!(64000)).is_err());
        assert!(path.is_dir());
    }

    #[test]
    fn preference_rmw_rejects_non_object_roots_before_running_patch() {
        let guard = TempDir::new("preferences-root-shape");
        let path = guard.path().join("preferences.json");
        for invalid in ["[]", "[null]", "null", "true", "17", r#""text""#] {
            let original = invalid.as_bytes().to_vec();
            std::fs::write(&path, &original).unwrap();
            // Fail before the locked patch in the red state, so the test cannot poison the owner.
            assert!(
                read_preference_value(&path).is_err(),
                "accepted non-object preferences root: {invalid}"
            );
            let mut patch_ran = false;
            let result = update_preferences_at(&path, |value| {
                patch_ran = true;
                value["context_windows"] = serde_json::json!({"splash": 64000});
                Ok(())
            });
            assert!(result.is_err(), "updated non-object root: {invalid}");
            assert!(!patch_ran, "ran patch for non-object root: {invalid}");
            assert_eq!(std::fs::read(&path).unwrap(), original);
        }

        std::fs::write(&path, b"{}").unwrap();
        let updated = update_preferences_at(&path, |value| {
            value["context_windows"] = serde_json::json!({"splash": 64000});
            Ok(())
        })
        .unwrap();
        assert_eq!(updated.context_windows["splash"], 64000);
    }

    #[test]
    fn preferences_concurrent_writers_merge_latest_and_profiles_are_isolated() {
        let guard = TempDir::new("preferences-concurrent");
        let path = guard.path().join("preferences.json");
        let gate = std::sync::Arc::new(std::sync::Barrier::new(3));
        let mut workers = Vec::new();
        for index in 0..3 {
            let path = path.clone();
            let gate = gate.clone();
            workers.push(std::thread::spawn(move || {
                gate.wait();
                if index == 0 {
                    set_context_window_at(&path, "splash".into(), serde_json::json!(64000))
                        .unwrap();
                } else if index == 1 {
                    set_context_window_at(&path, "lmstudio".into(), serde_json::json!(8192))
                        .unwrap();
                } else {
                    set_provider_preferences_at(
                        &path,
                        SetModelProviderSettingsInput {
                            provider: "splash".into(),
                            endpoint: Some("http://local.invalid".into()),
                            ..Default::default()
                        },
                    )
                    .unwrap();
                }
            }));
        }
        for worker in workers {
            worker.join().unwrap();
        }
        let saved = read_preferences_at(&path).unwrap();
        assert_eq!(saved.context_windows["splash"], 64000);
        assert_eq!(saved.context_windows["lmstudio"], 8192);
        assert_eq!(
            saved.model_provider.providers["splash"].endpoint.as_deref(),
            Some("http://local.invalid")
        );
        for profile in ["dev", "stage", "slice-verify", "release"] {
            let dir = guard.path().join(profile);
            std::fs::create_dir(&dir).unwrap();
            let separate = dir.join("preferences.json");
            assert_eq!(
                saved_context_window_at(&separate, "splash".into())
                    .unwrap()
                    .saved_window,
                None
            );
        }
    }

    #[cfg(unix)]
    #[test]
    fn preference_write_failure_keeps_old_bytes_permissions_and_rejects_links() {
        use std::os::unix::fs::{symlink, PermissionsExt};
        let guard = TempDir::new("preferences-atomic");
        let path = guard.path().join("preferences.json");
        std::fs::write(&path, r#"{"extension":{"keep":true}}"#).unwrap();
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o600)).unwrap();
        set_context_window_at(&path, "splash".into(), serde_json::json!(64000)).unwrap();
        assert_eq!(
            std::fs::metadata(&path).unwrap().permissions().mode() & 0o777,
            0o600
        );
        let before = std::fs::read(&path).unwrap();
        std::fs::set_permissions(guard.path(), std::fs::Permissions::from_mode(0o500)).unwrap();
        let result = set_context_window_at(&path, "splash".into(), serde_json::json!(32000));
        std::fs::set_permissions(guard.path(), std::fs::Permissions::from_mode(0o700)).unwrap();
        assert!(result.is_err());
        assert_eq!(std::fs::read(&path).unwrap(), before);
        assert_eq!(std::fs::read_dir(guard.path()).unwrap().count(), 1);
        let link = guard.path().join("linked.json");
        symlink(&path, &link).unwrap();
        assert!(set_context_window_at(&link, "splash".into(), serde_json::json!(32000)).is_err());
        assert_eq!(std::fs::read(&path).unwrap(), before);
        assert!(std::fs::symlink_metadata(&link)
            .unwrap()
            .file_type()
            .is_symlink());
    }

    #[cfg(unix)]
    #[test]
    fn readonly_preference_file_is_not_bypassed_by_rename() {
        use std::os::unix::fs::PermissionsExt;
        let guard = TempDir::new("preferences-readonly");
        let path = guard.path().join("preferences.json");
        std::fs::write(&path, "{}").unwrap();
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o400)).unwrap();
        let result = set_context_window_at(&path, "splash".into(), serde_json::json!(64000));
        let actual = std::fs::read(&path).unwrap();
        let mode = std::fs::metadata(&path).unwrap().permissions().mode() & 0o777;
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o600)).unwrap();
        assert!(result.is_err());
        assert_eq!(actual, b"{}");
        assert_eq!(mode, 0o400);
    }

    #[test]
    fn colliding_staged_file_is_not_deleted_or_overwritten() {
        let guard = TempDir::new("preferences-stale-stage");
        let path = guard.path().join("preferences.json");
        std::fs::write(&path, "{}").unwrap();
        let result;
        let temporary;
        {
            let _lock = PREFERENCES_LOCK.lock().unwrap();
            let id = PREFERENCE_TEMP_ID.load(std::sync::atomic::Ordering::Relaxed);
            temporary = guard
                .path()
                .join(format!(".preferences-{}-{id}.tmp", std::process::id()));
            std::fs::write(&temporary, "unowned staged bytes").unwrap();
            result = write_preference_value(
                &path,
                &serde_json::json!({"context_windows":{"splash":64000}}),
            );
        }
        assert!(result.is_err());
        assert_eq!(
            std::fs::read_to_string(&temporary).unwrap(),
            "unowned staged bytes"
        );
        assert_eq!(std::fs::read_to_string(&path).unwrap(), "{}");
    }

    #[test]
    fn sidecar_install_requires_marker_and_bin() {
        let guard = TempDir::new("sidecar-install-test");
        let dir = guard.path();
        std::fs::create_dir_all(dir.join("bin")).expect("mkdir");
        assert!(!super::sidecar_install_complete(dir, "test"));

        std::fs::write(super::sidecar_bin_path(dir), b"#!/bin/sh\n").expect("write bin");
        assert!(!super::sidecar_install_complete(dir, "test"));

        std::fs::write(dir.join(".install-complete"), "test").expect("write marker");
        assert!(super::sidecar_install_complete(dir, "test"));
    }

    #[test]
    fn sidecar_install_reclaims_failed_stage_and_activates_complete_archive() {
        let guard = TempDir::new("sidecar-install-lifecycle");
        let dir = guard.path();
        let install = dir.join("sidecar");
        let stage = dir.join("sidecar.staging");
        let archive = dir.join("sidecar.tar.gz");
        let source = dir.join("source");
        std::fs::create_dir_all(&source).unwrap();
        std::fs::create_dir_all(&stage).unwrap();
        std::fs::write(stage.join("old-partial"), "old").unwrap();
        std::fs::write(&archive, "corrupt archive").unwrap();

        assert!(super::install_sidecar_archive(&archive, &install).is_err());
        assert!(!stage.exists());
        assert!(!install.exists());

        let pack = || {
            assert!(std::process::Command::new("tar")
                .arg("-czf")
                .arg(&archive)
                .arg("-C")
                .arg(&source)
                .arg(".")
                .status()
                .unwrap()
                .success());
        };
        std::fs::write(source.join("partial-payload"), "extracted data").unwrap();
        pack();
        assert!(super::install_sidecar_archive(&archive, &install).is_err());
        assert!(!stage.exists());
        assert!(!install.exists());

        std::fs::create_dir_all(source.join("bin")).unwrap();
        std::fs::write(super::sidecar_bin_path(&source), "sidecar").unwrap();
        pack();
        super::install_sidecar_archive(&archive, &install).unwrap();
        let first_digest = super::sidecar_archive_digest(&archive).unwrap();
        assert!(super::sidecar_install_complete(&install, &first_digest));
        assert!(!stage.exists());

        // Same archive is not extracted again; a changed archive with the same
        // application version replaces the one fixed installation directory.
        std::fs::write(install.join("reuse-sentinel"), "do not re-extract").unwrap();
        super::install_sidecar_archive(&archive, &install).unwrap();
        assert!(install.join("reuse-sentinel").is_file());
        std::fs::write(super::sidecar_bin_path(&source), "new sidecar").unwrap();
        pack();
        let second_digest = super::sidecar_archive_digest(&archive).unwrap();
        assert_ne!(first_digest, second_digest);
        super::install_sidecar_archive(&archive, &install).unwrap();
        assert!(super::sidecar_install_complete(&install, &second_digest));
        assert!(!install.join("reuse-sentinel").exists());
        assert_eq!(
            std::fs::read_to_string(super::sidecar_bin_path(&install)).unwrap(),
            "new sidecar"
        );
        assert!(!stage.exists());

        std::fs::write(&archive, "broken update").unwrap();
        assert!(super::install_sidecar_archive(&archive, &install).is_err());
        assert!(super::sidecar_install_complete(&install, &second_digest));
        assert!(!stage.exists());
    }

    #[test]
    fn sidecar_runtime_has_one_os_lock_owner() {
        let guard = TempDir::new("sidecar-owner-lock");
        let root = guard.path();
        let owner = super::acquire_sidecar_lock(root).unwrap();
        assert!(super::acquire_sidecar_lock(root).is_err());
        drop(owner);
        super::acquire_sidecar_lock(root).unwrap();
        assert_eq!(std::fs::read_dir(root).unwrap().count(), 1);
    }

    #[test]
    fn context_window_overrides_render_deterministically() {
        let mut windows = std::collections::HashMap::new();
        windows.insert("strata".to_string(), 524_288u32);
        windows.insert("openai".to_string(), 128_000u32);
        windows.insert("".to_string(), 1u32);
        windows.insert("gemini".to_string(), 0u32);
        windows.insert("stub".to_string(), 8192u32);
        windows.insert("unknown-provider".to_string(), 8192u32);
        assert_eq!(
            super::render_context_window_overrides(&windows).as_deref(),
            Some("openai:128000,strata:524288")
        );
        assert_eq!(
            super::render_context_window_overrides(&std::collections::HashMap::new()),
            None
        );
    }

    #[test]
    fn sidecar_readiness_probe_requires_a_listening_port() {
        let listener = std::net::TcpListener::bind("127.0.0.1:0").expect("bind");
        let addr = listener.local_addr().expect("addr");
        // 已连接的客户端持有本端端口但不监听。释放监听端口后，原编号可能被复用。
        let client = std::net::TcpStream::connect(addr).expect("connect");
        let client_port = client.local_addr().expect("client addr").port();
        assert!(
            super::wait_for_sidecar_port(addr.port(), std::time::Duration::from_secs(1)).is_ok(),
            "listening port should be ready"
        );
        assert!(
            super::wait_for_sidecar_port(client_port, std::time::Duration::from_millis(300))
                .is_err(),
            "a non-listening port must not report ready"
        );
    }

    #[test]
    fn provider_save_retains_hidden_fields_other_providers_and_window_preferences() {
        let guard = TempDir::new("provider-save");
        let path = guard.path().join("preferences.json");
        let original = serde_json::json!({
            "model_provider": {
                "selected_provider": "strata",
                "providers": {
                    "strata": {"model": "old-model"},
                    "splash": {"thinking": "enabled", "reasoning_effort": "high",
                        "purpose_models": {"writer": "writer-model"}}
                }
            },
            "context_windows": {"splash": 64000}
        });
        std::fs::write(&path, original.to_string()).unwrap();
        let secret_path = path.with_file_name(PROVIDER_SECRETS_FILE);
        set_provider_preferences_at(
            &path,
            SetModelProviderSettingsInput {
                provider: "splash".into(),
                model: Some("new-model".into()),
                endpoint: Some("http://localhost:8000/v1".into()),
                api_key: Some("synthetic-key".into()),
                ..Default::default()
            },
        )
        .unwrap();
        let value = read_preference_value(&path).unwrap();
        assert_eq!(value["model_provider"]["selected_provider"], "splash");
        assert_eq!(
            value["model_provider"]["providers"]["strata"],
            original["model_provider"]["providers"]["strata"]
        );
        assert_eq!(value["context_windows"], original["context_windows"]);
        assert_eq!(
            value["model_provider"]["providers"]["splash"]["thinking"],
            "enabled"
        );
        assert_eq!(
            value["model_provider"]["providers"]["splash"]["reasoning_effort"],
            "high"
        );
        // Unknown settings are preserved by the generic atomic patch, but
        // retired role overrides no longer enter the typed runtime settings.
        assert_eq!(
            value["model_provider"]["providers"]["splash"]["purpose_models"],
            original["model_provider"]["providers"]["splash"]["purpose_models"]
        );
        let preferences = read_preferences_at(&path).unwrap();
        let settings =
            settings_with_key_state(&preferences.model_provider, &ProviderSecrets::default());
        let runtime = serde_json::to_value(settings).unwrap();
        assert!(runtime["providers"]["splash"]
            .get("purpose_models")
            .is_none());
        assert_eq!(
            value["model_provider"]["providers"]["splash"]["model"],
            "new-model"
        );
        let previous_key_bytes = std::fs::read(&secret_path).unwrap();
        set_provider_preferences_at(
            &path,
            SetModelProviderSettingsInput {
                provider: "splash".into(),
                model: Some("another-model".into()),
                endpoint: Some("http://localhost:8000/v1".into()),
                ..Default::default()
            },
        )
        .unwrap();
        assert!(std::fs::read(&secret_path).unwrap() == previous_key_bytes);
        assert!(!std::fs::read_to_string(&path)
            .unwrap()
            .contains("synthetic-key"));
    }

    #[cfg(unix)]
    #[test]
    fn provider_save_readonly_preferences_do_not_change_existing_secret() {
        use std::os::unix::fs::PermissionsExt;
        let guard = TempDir::new("provider-save-readonly");
        let path = guard.path().join("preferences.json");
        let secret_path = path.with_file_name(PROVIDER_SECRETS_FILE);
        set_provider_preferences_at(
            &path,
            SetModelProviderSettingsInput {
                provider: "splash".into(),
                model: Some("old-model".into()),
                api_key: Some("synthetic-old".into()),
                ..Default::default()
            },
        )
        .unwrap();
        let before = std::fs::read(&path).unwrap();
        let old_secret = std::fs::read(&secret_path).unwrap();
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o400)).unwrap();
        let result = set_provider_preferences_at(
            &path,
            SetModelProviderSettingsInput {
                provider: "splash".into(),
                model: Some("new-model".into()),
                api_key: Some("synthetic-new".into()),
                ..Default::default()
            },
        );
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o600)).unwrap();
        assert!(result.is_err());
        assert!(std::fs::read(&path).unwrap() == before);
        assert!(std::fs::read(&secret_path).unwrap() == old_secret);
    }

    #[cfg(target_os = "macos")]
    #[test]
    fn provider_save_failed_preference_replace_restores_original_secret() {
        let guard = TempDir::new("provider-save-immutable");
        let path = guard.path().join("preferences.json");
        let secret_path = path.with_file_name(PROVIDER_SECRETS_FILE);
        set_provider_preferences_at(
            &path,
            SetModelProviderSettingsInput {
                provider: "splash".into(),
                model: Some("old-model".into()),
                api_key: Some("synthetic-old".into()),
                ..Default::default()
            },
        )
        .unwrap();
        let before = std::fs::read(&path).unwrap();
        let old_secret = std::fs::read(&secret_path).unwrap();
        // A real macOS rename rejection after the file passes readonly preflight.
        assert!(Command::new("/usr/bin/chflags")
            .arg("uchg")
            .arg(&path)
            .status()
            .unwrap()
            .success());
        let result = set_provider_preferences_at(
            &path,
            SetModelProviderSettingsInput {
                provider: "splash".into(),
                model: Some("new-model".into()),
                api_key: Some("synthetic-new".into()),
                ..Default::default()
            },
        );
        assert!(Command::new("/usr/bin/chflags")
            .arg("nouchg")
            .arg(&path)
            .status()
            .unwrap()
            .success());
        assert!(result.unwrap_err().contains("failed to replace settings"));
        assert!(std::fs::read(&path).unwrap() == before);
        assert!(std::fs::read(&secret_path).unwrap() == old_secret);
        assert_eq!(std::fs::read_dir(guard.path()).unwrap().count(), 2);
    }

    fn temp_secrets_dir(tag: &str) -> TempDir {
        TempDir::new(&format!("secrets-{tag}"))
    }

    fn temp_secrets_path(tag: &str) -> (TempDir, PathBuf) {
        let guard = temp_secrets_dir(tag);
        let path = guard.path().join(PROVIDER_SECRETS_FILE);
        (guard, path)
    }

    #[test]
    fn decodes_model_provider_settings_from_frontend_camel_case_payload() {
        let input: SetModelProviderSettingsInput = serde_json::from_value(serde_json::json!({
          "provider": "deepseek",
          "model": "deepseek-chat",
          "endpoint": "https://api.deepseek.com",
          "apiKey": "secret",
          "clearApiKey": false
        }))
        .expect("frontend payload should decode");

        assert_eq!(input.provider, "deepseek");
        assert_eq!(input.model.as_deref(), Some("deepseek-chat"));
        assert_eq!(input.endpoint.as_deref(), Some("https://api.deepseek.com"));
        assert_eq!(input.api_key.as_deref(), Some("secret"));
        assert!(!input.clear_api_key);
    }

    #[test]
    fn pending_message_is_durable_immutable_and_scoped() {
        let root = temp_secrets_dir("message-outbox");
        let dir = root.path().join("work-a").join("session-a");
        let message = serde_json::json!({"turn_id":"message-1","work_id":"work-a","session_id":"session-a","text":"  原文\n不改写  "});
        write_submission(&dir, &message).expect("write before send");
        write_submission(&dir, &message).expect("same identity is idempotent");
        let restored: serde_json::Value =
            serde_json::from_str(&std::fs::read_to_string(dir.join("message-1.json")).unwrap())
                .unwrap();
        assert_eq!(restored, message);
        let mut rejected = message.clone();
        rejected["delivery_status"] = serde_json::json!("rejected");
        write_submission(&dir, &rejected).expect("keep rejected original");
        write_submission(&dir, &message).expect("cannot clear rejection by retransmitting");
        let retained: serde_json::Value =
            serde_json::from_str(&std::fs::read_to_string(dir.join("message-1.json")).unwrap())
                .unwrap();
        assert_eq!(retained["delivery_status"], "rejected");
        assert!(!root
            .path()
            .join("work-b")
            .join("session-a")
            .join("message-1.json")
            .exists());
        let mut changed = message.clone();
        changed["text"] = serde_json::json!("different");
        assert!(write_submission(&dir, &changed).is_err());
        assert!(submission_component("../other").is_err());
        assert!(submission_component("a/b").is_err());
    }

    #[test]
    fn validates_desktop_profile_names() {
        assert_eq!(
            normalize_desktop_profile(" stage-1 ").expect("profile should be valid"),
            Some("stage-1".into())
        );
        assert_eq!(
            normalize_desktop_profile("  ").expect("blank profile disables scoping"),
            None
        );
        assert!(normalize_desktop_profile("../stage").is_err());
        assert!(normalize_desktop_profile("stage dev").is_err());
    }

    #[test]
    fn provider_secrets_round_trip_through_local_file() {
        let (_guard, path) = temp_secrets_path("round-trip");
        // 与桌面命令一样持锁写入，避免抢占其他偏好写入正在使用的暂存序号。
        let _lock = PREFERENCES_LOCK.lock().unwrap();

        // 缺文件视为空：判断"是否已配置"绝不读不存在的密钥，也绝不报错。
        let empty = read_provider_secrets_at(&path).expect("missing file reads as empty");
        assert!(!provider_secret_present(&empty, "deepseek"));

        let mut secrets = ProviderSecrets::default();
        secrets.api_keys.insert("deepseek".into(), "sk-test".into());
        write_provider_secrets_at(&path, &secrets).expect("write secrets");

        let loaded = read_provider_secrets_at(&path).expect("read secrets");
        assert_eq!(
            loaded.api_keys.get("deepseek").map(String::as_str),
            Some("sk-test")
        );
        assert!(provider_secret_present(&loaded, "deepseek"));
    }

    #[test]
    fn accepts_openai_compatible_vendor_matrix_and_rejects_unknown() {
        for vendor in [
            "openai",
            "openai_subscription",
            "minimax",
            "minimax_cn",
            "zhipu",
            "kimi",
            "gemini",
        ] {
            assert_eq!(
                normalize_provider_id(vendor.to_string()).expect("vendor should be allowed"),
                vendor
            );
        }

        assert!(normalize_provider_id("not-a-vendor".to_string()).is_err());
    }

    #[test]
    fn accepts_local_provider_ids_and_rejects_unknown() {
        for provider in ["lmstudio", "splash", "strata"] {
            assert_eq!(
                normalize_provider_id(provider.to_string())
                    .expect("local provider should be allowed"),
                provider
            );
        }

        assert!(normalize_provider_id("not-a-provider".to_string()).is_err());
        assert!(normalize_provider_id("stub".to_string()).is_err());

        // A stored test-only selection must never be exposed as a live provider.
        let settings = settings_with_key_state(
            &ModelProviderPreferences {
                selected_provider: Some("stub".into()),
                ..Default::default()
            },
            &ProviderSecrets::default(),
        );
        assert!(settings.selected_provider.is_none());
        assert!(!settings.providers.contains_key("stub"));
    }

    #[test]
    fn openai_api_key_and_subscription_secrets_are_isolated_per_auth_method() {
        let (_guard, path) = temp_secrets_path("openai-auth-methods");
        let _lock = PREFERENCES_LOCK.lock().unwrap();

        let mut secrets = ProviderSecrets::default();
        secrets.api_keys.insert("openai".into(), "sk-api".into());
        secrets
            .api_keys
            .insert("openai_subscription".into(), "tok-sub".into());
        write_provider_secrets_at(&path, &secrets).expect("write secrets");

        let loaded = read_provider_secrets_at(&path).expect("read secrets");
        assert_eq!(
            loaded.api_keys.get("openai").map(String::as_str),
            Some("sk-api")
        );
        assert_eq!(
            loaded
                .api_keys
                .get("openai_subscription")
                .map(String::as_str),
            Some("tok-sub")
        );
        assert!(provider_secret_present(&loaded, "openai"));
        assert!(provider_secret_present(&loaded, "openai_subscription"));
    }

    #[cfg(unix)]
    #[test]
    fn secret_file_is_written_with_owner_only_permissions() {
        use std::os::unix::fs::PermissionsExt;

        let (_guard, path) = temp_secrets_path("perms");
        let _lock = PREFERENCES_LOCK.lock().unwrap();
        write_provider_secrets_at(&path, &ProviderSecrets::default()).expect("write secrets");

        let mode = std::fs::metadata(&path)
            .expect("metadata")
            .permissions()
            .mode()
            & 0o777;
        assert_eq!(mode, 0o600);
    }
}

// 仅允许读取作者在系统选择器里亲自选中的图片。不接受前端传入的路径。
// 5 MiB 原件经 Base64 编码后仍留有工作台消息空间。
#[tauri::command]
async fn pick_work_cover(
    app: tauri::AppHandle,
    title: String,
) -> Result<tauri::ipc::Response, String> {
    use std::io::Read;
    use tauri_plugin_dialog::DialogExt;

    const LIMIT: u64 = 5 * 1024 * 1024;
    let Some(selected) = app
        .dialog()
        .file()
        .set_title(&title)
        .add_filter(title.clone(), &["jpg", "jpeg", "png", "webp"])
        .blocking_pick_file()
    else {
        return Ok(tauri::ipc::Response::new(Vec::<u8>::new()));
    };
    let path = selected.into_path().map_err(|_| "invalid_cover")?;
    let file = std::fs::File::open(path).map_err(|_| "cover_unreadable")?;
    let mut bytes = Vec::new();
    file.take(LIMIT + 1)
        .read_to_end(&mut bytes)
        .map_err(|_| "cover_unreadable")?;
    if bytes.is_empty() || bytes.len() as u64 > LIMIT {
        return Err("invalid_cover".into());
    }
    Ok(tauri::ipc::Response::new(bytes))
}

pub fn run() {
    let app = tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .invoke_handler(tauri::generate_handler![
            pick_work_cover,
            save_user_message,
            read_composer_drafts,
            save_composer_drafts,
            list_user_messages,
            remove_user_message,
            get_sidecar_startup_status,
            get_assistant_display_name,
            set_assistant_display_name,
            get_model_provider_settings,
            get_model_context_window,
            set_model_context_window,
            set_model_provider_settings,
            get_model_provider_api_key
        ])
        .setup(|app| {
            if cfg!(debug_assertions) {
                // 开发态：后端由 scripts/dev.sh 的 `mix phx.server` 提供，不在此拉起 sidecar。
                app.handle().plugin(
                    tauri_plugin_log::Builder::default()
                        .level(log::LevelFilter::Info)
                        .build(),
                )?;
            } else {
                // 打包态：拉起自包含的 Phoenix sidecar 后端。启动/就绪等待放到后台线程，
                // 不让窗口被 15s 探测阻塞；状态供前端在失败后给出恢复文案。
                app.manage(SidecarStatus(Mutex::new("starting".to_string())));
                app.manage(SidecarChild {
                    closing: AtomicBool::new(false),
                    owner: Mutex::new(None),
                });

                let handle = app.handle().clone();

                std::thread::spawn(move || match spawn_sidecar(&handle) {
                    Ok(()) => {
                        set_sidecar_status(&handle, "ready");
                    }
                    Err(error) => {
                        eprintln!("[sidecar] 启动失败: {error}");
                        set_sidecar_status(&handle, "failed");
                    }
                });
            }
            Ok(())
        })
        .on_window_event(|window, event| {
            if let tauri::WindowEvent::CloseRequested { .. } = event {
                window.app_handle().exit(0);
            }
        })
        .build(tauri::generate_context!())
        .expect("error while building tauri application");

    app.run(|app_handle, event| {
        if let tauri::RunEvent::Exit = event {
            shutdown_sidecar(app_handle);
        }
    });
}
