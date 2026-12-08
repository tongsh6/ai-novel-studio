// Design: docs/design/ui/46-state-and-feedback.md §9.10, 48-design-system-and-tokens.md §4–§5
import { useEffect, useState } from "react";
import { ChevronRight, RefreshCw, X } from "lucide-react";
import {
  configureProvider,
  getProviderOptions,
  listProviderModels,
  testProviderConnection,
  type ProviderId,
  type ProviderModelOption,
  type ProviderOptionsResponse,
} from "../../lib/modelProvider";
import { COMMON, SETTINGS } from "../../lib/copy";
import {
  Button,
  Dialog,
  DialogBody,
  DialogFooter,
  DialogHeader,
  Field,
  IconButton,
  Input,
  Select,
} from "../ui";
import { ModelContextWindowSettings } from "./ModelContextWindowSettings";
import styles from "./ProviderSettingsDialog.module.css";

export interface ProviderSettingsDialogProps {
  onClose: () => void;
  onSaved: () => Promise<void> | void;
}

export function ProviderSettingsDialog({ onClose, onSaved }: ProviderSettingsDialogProps) {
  const [options, setOptions] = useState<ProviderOptionsResponse | null>(null);
  const [selectedProvider, setSelectedProvider] = useState<ProviderId>("lmstudio");
  const [model, setModel] = useState("");
  const [endpoint, setEndpoint] = useState("");
  const [apiKey, setApiKey] = useState("");
  const [models, setModels] = useState<ProviderModelOption[]>([]);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    let active = true;
    void getProviderOptions()
      .then((opts) => {
        if (!active) return;
        setOptions(opts);
        const current =
          opts.providers.find((provider) => provider.id === opts.current_provider) ??
          opts.providers[0];
        if (current) {
          setSelectedProvider(current.id);
          setModel(current.model ?? "");
          setEndpoint(current.endpoint ?? "");
        }
      })
      .catch((err) => {
        if (!active) return;
        setStatusMessage(SETTINGS.loadFailed(err instanceof Error ? err.message : String(err)));
      });
    return () => {
      active = false;
    };
  }, []);

  const activeProviderOption = options?.providers.find(
    (provider) => provider.id === selectedProvider,
  );

  const ready = Boolean(activeProviderOption);

  const handleRefreshModels = async () => {
    if (!ready || busy) return;
    setBusy(true);
    setStatusMessage(null);
    try {
      const res = await listProviderModels({
        provider: selectedProvider,
        endpoint: endpoint || undefined,
        apiKey: apiKey || undefined,
      });
      setModels(res.models);
      if (!res.ok) setStatusMessage(res.message ?? SETTINGS.fetchModelsFailed);
    } finally {
      setBusy(false);
    }
  };

  const handleTest = async () => {
    if (!ready || busy) return;
    setBusy(true);
    setStatusMessage(null);
    try {
      const res = await testProviderConnection({
        provider: selectedProvider,
        model: model || undefined,
        endpoint: endpoint || undefined,
        apiKey: apiKey || undefined,
      });
      setStatusMessage(res.ok ? SETTINGS.connectionOk : (res.message ?? SETTINGS.connectionFailed));
    } finally {
      setBusy(false);
    }
  };

  const handleSave = async () => {
    if (!ready || busy) return;
    setBusy(true);
    setStatusMessage(null);
    try {
      await configureProvider({
        provider: selectedProvider,
        model: model || undefined,
        endpoint: endpoint || undefined,
        apiKey: apiKey || undefined,
      });
      setApiKey("");
      await onSaved();
      setStatusMessage(SETTINGS.savedNotice);
      onClose();
    } catch (err) {
      setStatusMessage(SETTINGS.saveFailed(err instanceof Error ? err.message : String(err)));
    } finally {
      setBusy(false);
    }
  };

  return (
    <Dialog
      open
      onOpenChange={(nextOpen) => {
        if (!nextOpen && !busy) onClose();
      }}
      size="md"
    >
      <DialogHeader
        title={SETTINGS.dialogTitle}
        trailing={
          <IconButton label={COMMON.close} disabled={busy} onClick={onClose}>
            <X size={15} aria-hidden="true" />
          </IconButton>
        }
      />

      <DialogBody>
        <Field label={SETTINGS.providerLabel} htmlFor="provider-select">
          <Select
            id="provider-select"
            autoFocus
            disabled={!ready || busy}
            value={selectedProvider}
            onChange={(event) => {
              const id = event.target.value as ProviderId;
              setSelectedProvider(id);
              const opt = options?.providers.find((provider) => provider.id === id);
              setModel(opt?.model ?? "");
              setEndpoint(opt?.endpoint ?? "");
              setApiKey("");
              setModels([]);
            }}
          >
            {(options?.providers ?? []).map((provider) => (
              <option key={provider.id} value={provider.id}>
                {provider.display_name || provider.label}
              </option>
            ))}
          </Select>
        </Field>

        {activeProviderOption?.supports_endpoint && (
          <Field label={SETTINGS.endpointLabel} htmlFor="provider-endpoint">
            <Input
              id="provider-endpoint"
              disabled={busy}
              value={endpoint}
              onChange={(event) => setEndpoint(event.target.value)}
              placeholder={SETTINGS.endpointPlaceholder}
            />
          </Field>
        )}

        {activeProviderOption?.supports_api_key && (
          <Field
            label={
              <>
                {SETTINGS.apiKeyLabel}
                {activeProviderOption.api_key_configured ? SETTINGS.apiKeyConfiguredHint : ""}
              </>
            }
            htmlFor="provider-api-key"
          >
            <Input
              id="provider-api-key"
              type="password"
              disabled={busy}
              value={apiKey}
              onChange={(event) => setApiKey(event.target.value)}
              placeholder={SETTINGS.apiKeyPlaceholder}
            />
          </Field>
        )}

        <Field label={SETTINGS.modelLabel} htmlFor="provider-model">
          <div className={styles.modelRow}>
            <Input
              id="provider-model"
              disabled={!ready || busy}
              list="provider-models-list"
              value={model}
              onChange={(event) => setModel(event.target.value)}
              placeholder={SETTINGS.modelPlaceholder}
            />
            <datalist id="provider-models-list">
              {models.map((item) => (
                <option key={item.id} value={item.id} />
              ))}
            </datalist>
            <Button
              variant="secondary"
              size="lg"
              disabled={!ready || busy}
              leadingIcon={<RefreshCw size={13} aria-hidden="true" />}
              onClick={() => void handleRefreshModels()}
            >
              {SETTINGS.fetchModels}
            </Button>
          </div>
        </Field>

        <details className={styles.advancedSection}>
          <summary className={styles.advancedSummary}>
            <ChevronRight size={14} className={styles.advancedChevron} aria-hidden="true" />
            <span>{SETTINGS.advancedHeading}</span>
          </summary>
          {ready && <ModelContextWindowSettings provider={selectedProvider} />}
        </details>
      </DialogBody>

      <DialogFooter
        status={
          statusMessage ? (
            <div className={styles.statusMessage} role="status">
              {statusMessage}
            </div>
          ) : null
        }
        leading={
          <Button
            variant="secondary"
            size="md"
            disabled={!ready || busy}
            onClick={() => void handleTest()}
          >
            {SETTINGS.testConnection}
          </Button>
        }
      >
        <Button variant="ghost" size="md" disabled={busy} onClick={onClose}>
          {COMMON.close}
        </Button>
        <Button
          variant="primary"
          size="md"
          disabled={!ready}
          loading={busy}
          onClick={() => void handleSave()}
        >
          {COMMON.save}
        </Button>
      </DialogFooter>
    </Dialog>
  );
}
