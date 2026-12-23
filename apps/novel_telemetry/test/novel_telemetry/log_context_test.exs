defmodule NovelTelemetry.LogContextTest do
  use ExUnit.Case, async: true

  alias NovelTelemetry.LogContext

  setup do
    # Reset metadata between tests to avoid cross-contamination
    Logger.reset_metadata([])
    :ok
  end

  describe "with_request_owner/2" do
    test "uses one work identity and the actual run's session and author turn" do
      LogContext.restore(work_id: "previous", session_id: "previous-session")

      LogContext.with_request_owner(
        %{work_id: "book", session_id: "session", parent_turn_ref: "turn", run_id: "run"},
        fn ->
          meta = Logger.metadata()
          assert meta[:work_id] == "book"
          assert meta[:session_id] == "session"
          assert meta[:turn_id] == "turn"
          assert meta[:agent_run_id] == "run"
          refute Keyword.has_key?(meta, :workspace_id)
        end
      )

      assert Logger.metadata()[:work_id] == "previous"
      assert Logger.metadata()[:session_id] == "previous-session"
      refute Keyword.has_key?(Logger.metadata(), :agent_run_id)
    end

    test "operation without author scope does not inherit unrelated prior identity" do
      LogContext.restore(work_id: "previous", session_id: "old-session", turn_id: "old-turn")

      assert_raise RuntimeError, "end", fn ->
        LogContext.with_request_owner(%{run_id: "maintenance"}, fn ->
          assert Logger.metadata()[:agent_run_id] == "maintenance"
          refute Keyword.has_key?(Logger.metadata(), :work_id)
          refute Keyword.has_key?(Logger.metadata(), :turn_id)
          refute Keyword.has_key?(Logger.metadata(), :session_id)
          raise "end"
        end)
      end

      assert Logger.metadata()[:work_id] == "previous"
      assert Logger.metadata()[:turn_id] == "old-turn"
      assert Logger.metadata()[:session_id] == "old-session"
    end
  end

  test "private request evidence never enters generic Logger metadata or snapshots" do
    refs = %{base_refs: ["work:private-evidence"], observation_refs: []}

    LogContext.with_provider_call("pcall-private", "prun-private", refs, fn ->
      refute Keyword.has_key?(Logger.metadata(), :provider_request_refs)
      refute Keyword.has_key?(LogContext.snapshot(), :provider_request_refs)
      refute inspect(Logger.metadata()) =~ "work:private-evidence"
      refute inspect(LogContext.snapshot()) =~ "work:private-evidence"
    end)
  end

  test "a turn switch inside nested calls cannot restore invalidated request evidence" do
    LogContext.restore(work_id: "work-old", turn_id: "turn-old", session_id: "session-old")

    LogContext.with_provider_call("call-outer", "run-outer", %{base_refs: ["work:old"]}, fn ->
      LogContext.with_provider_call("call-inner", "run-inner", %{base_refs: ["work:inner"]}, fn ->
        LogContext.restore(work_id: "work-new", turn_id: "turn-new", session_id: "session-new")
      end)

      assert LogContext.provider_request_refs() == nil
      refute Keyword.has_key?(Logger.metadata(), :provider_call_ref)
      refute Keyword.has_key?(Logger.metadata(), :provider_run_ref)
      assert Logger.metadata()[:turn_id] == "turn-new"
    end)

    assert LogContext.provider_request_refs() == nil
    assert Logger.metadata()[:work_id] == "work-new"
    refute Keyword.has_key?(Logger.metadata(), :provider_call_ref)
  end

  test "explicit restoration survives exceptional unwinding of invalidated nested calls" do
    LogContext.with_provider_call("call-outer", "run-outer", %{base_refs: ["work:old"]}, fn ->
      assert_raise RuntimeError, "after restore", fn ->
        LogContext.with_provider_call(
          "call-inner",
          "run-inner",
          %{base_refs: ["work:inner"]},
          fn ->
            LogContext.restore(
              work_id: "work-restored",
              turn_id: "turn-restored",
              provider_call_ref: "call-restored",
              provider_run_ref: "run-restored"
            )

            raise "after restore"
          end
        )
      end

      assert LogContext.provider_request_refs() == nil
      assert Logger.metadata()[:provider_call_ref] == "call-restored"
      assert Logger.metadata()[:provider_run_ref] == "run-restored"
    end)

    assert LogContext.provider_request_refs() == nil
    assert Logger.metadata()[:provider_call_ref] == "call-restored"
    assert Logger.metadata()[:turn_id] == "turn-restored"
  end

  describe "with_provider_call/4" do
    test "binds both allocated refs and private request evidence only inside the scope" do
      refs = %{base_refs: ["work:1"], observation_refs: []}

      assert :ok =
               LogContext.with_provider_call("pcall-1", "prun-1", refs, fn ->
                 meta = Logger.metadata()
                 assert Keyword.fetch!(meta, :provider_call_ref) == "pcall-1"
                 assert Keyword.fetch!(meta, :provider_run_ref) == "prun-1"
                 assert LogContext.provider_request_refs() == refs
                 refute Keyword.has_key?(meta, :provider_request_refs)
                 :ok
               end)

      meta = Logger.metadata()
      refute Keyword.has_key?(meta, :provider_call_ref)
      refute Keyword.has_key?(meta, :provider_run_ref)
      refute Keyword.has_key?(meta, :provider_request_refs)
      assert LogContext.provider_request_refs() == nil
    end

    test "restores the previous binding after normal, raise, throw, and exit" do
      previous_refs = %{base_refs: ["work:previous"], observation_refs: []}

      LogContext.with_provider_call("pcall-prev", "prun-prev", previous_refs, fn ->
        assert :done =
                 LogContext.with_provider_call("pcall-normal", "prun-normal", nil, fn ->
                   assert LogContext.provider_request_refs() == nil
                   :done
                 end)

        assert Keyword.fetch!(Logger.metadata(), :provider_call_ref) == "pcall-prev"
        assert LogContext.provider_request_refs() == previous_refs

        assert_raise RuntimeError, "boom", fn ->
          LogContext.with_provider_call("pcall-raise", "prun-raise", nil, fn -> raise "boom" end)
        end

        assert Keyword.fetch!(Logger.metadata(), :provider_call_ref) == "pcall-prev"
        assert Keyword.fetch!(Logger.metadata(), :provider_run_ref) == "prun-prev"
        assert LogContext.provider_request_refs() == previous_refs

        assert :thrown =
                 catch_throw(
                   LogContext.with_provider_call("pcall-throw", "prun-throw", nil, fn ->
                     throw(:thrown)
                   end)
                 )

        assert LogContext.provider_request_refs() == previous_refs

        assert :exited =
                 catch_exit(
                   LogContext.with_provider_call("pcall-exit", "prun-exit", nil, fn ->
                     exit(:exited)
                   end)
                 )

        assert Keyword.fetch!(Logger.metadata(), :provider_call_ref) == "pcall-prev"
        assert Keyword.fetch!(Logger.metadata(), :provider_run_ref) == "prun-prev"
        assert LogContext.provider_request_refs() == previous_refs
      end)

      assert LogContext.provider_request_refs() == nil
    end

    test "nested scopes restore the outer refs without touching unrelated metadata" do
      LogContext.with_provider_call(
        "pcall-outer",
        "prun-outer",
        %{base_refs: ["work:outer"], observation_refs: []},
        fn ->
          LogContext.put_step("outer-step")

          LogContext.with_provider_call(
            "pcall-inner",
            "prun-inner",
            %{base_refs: ["work:inner"], observation_refs: []},
            fn ->
              meta = Logger.metadata()
              assert Keyword.fetch!(meta, :provider_call_ref) == "pcall-inner"
              assert Keyword.fetch!(meta, :provider_run_ref) == "prun-inner"
              assert LogContext.provider_request_refs().base_refs == ["work:inner"]
              assert Keyword.fetch!(meta, :current_step) == "outer-step"
            end
          )

          meta = Logger.metadata()
          assert Keyword.fetch!(meta, :provider_call_ref) == "pcall-outer"
          assert Keyword.fetch!(meta, :provider_run_ref) == "prun-outer"
          assert LogContext.provider_request_refs().base_refs == ["work:outer"]
          assert Keyword.fetch!(meta, :current_step) == "outer-step"
        end
      )
    end

    test "parallel scopes keep their own refs" do
      parent = self()

      tasks =
        for index <- 1..2 do
          Task.async(fn ->
            result =
              LogContext.with_provider_call(
                "pcall-#{index}",
                "prun-#{index}",
                %{base_refs: ["work:#{index}"], observation_refs: []},
                fn ->
                  send(
                    parent,
                    {:in_scope, index, self(), Logger.metadata(),
                     LogContext.provider_request_refs()}
                  )

                  receive do
                    {:release, ^index} -> :ok
                  end

                  {index, Keyword.fetch!(Logger.metadata(), :provider_call_ref)}
                end
              )

            assert LogContext.provider_request_refs() == nil
            result
          end)
        end

      bindings =
        for _ <- 1..2 do
          assert_receive {:in_scope, index, pid, meta, evidence}
          assert Keyword.fetch!(meta, :provider_call_ref) == "pcall-#{index}"
          assert Keyword.fetch!(meta, :provider_run_ref) == "prun-#{index}"
          refute Keyword.has_key?(meta, :provider_request_refs)
          assert evidence.base_refs == ["work:#{index}"]
          {index, pid}
        end

      Enum.each(bindings, fn {index, pid} -> send(pid, {:release, index}) end)
      assert tasks |> Enum.map(&Task.await/1) |> Enum.sort() == [{1, "pcall-1"}, {2, "pcall-2"}]
    end

    test "unknown and explicitly empty request evidence remain different" do
      for refs <- [nil, %{}] do
        LogContext.with_provider_call("pcall-empty", "prun-empty", refs, fn ->
          assert LogContext.provider_request_refs() == refs
        end)
      end
    end

    test "mismatched correlation identifiers do not borrow the active private evidence" do
      LogContext.with_provider_call(
        "pcall-bound",
        "prun-bound",
        %{base_refs: ["work:bound"]},
        fn ->
          Logger.metadata(provider_call_ref: "pcall-other")
          assert LogContext.provider_request_refs() == nil
          Logger.metadata(provider_call_ref: "pcall-bound", provider_run_ref: "prun-other")
          assert LogContext.provider_request_refs() == nil
        end
      )
    end
  end

  test "a new turn clears stale private provider request evidence" do
    LogContext.with_provider_call("pcall-old", "prun-old", %{base_refs: ["work:old"]}, fn ->
      LogContext.restore(work_id: "new-work", turn_id: "new-turn", session_id: "new-session")
      assert LogContext.provider_request_refs() == nil
      refute Keyword.has_key?(Logger.metadata(), :provider_request_refs)
    end)
  end

  test "cross-process snapshots transfer correlation only, not a previous request's material" do
    LogContext.with_provider_call(
      "pcall-parent",
      "prun-parent",
      %{base_refs: ["work:parent"]},
      fn ->
        snap = LogContext.snapshot()
        refute Keyword.has_key?(snap, :provider_request_refs)

        task =
          Task.async(fn ->
            :ok = LogContext.restore(snap)
            assert Logger.metadata()[:provider_call_ref] == "pcall-parent"
            assert LogContext.provider_request_refs() == nil

            LogContext.with_provider_call(
              "pcall-child",
              "prun-child",
              %{base_refs: ["work:child"]},
              fn ->
                assert LogContext.provider_request_refs() == %{base_refs: ["work:child"]}
              end
            )

            assert LogContext.provider_request_refs() == nil
          end)

        Task.await(task)
        assert LogContext.provider_request_refs() == %{base_refs: ["work:parent"]}
      end
    )
  end

  test "explicit metadata restoration clears any active private request binding" do
    LogContext.with_provider_call(
      "pcall-before",
      "prun-before",
      %{base_refs: ["work:before"]},
      fn ->
        LogContext.restore(
          work_id: "work-after",
          provider_call_ref: "pcall-before",
          provider_run_ref: "prun-before"
        )

        assert LogContext.provider_request_refs() == nil
      end
    )
  end

  describe "cross-process" do
    # `Task.async` inherits parent metadata automatically (OTP 25+).
    # This test verifies the snapshot/restore path for `Kernel.spawn`.
    test "snapshot/restore in spawned process" do
      LogContext.restore(work_id: "parent-work")

      snap = LogContext.snapshot()

      parent = self()

      ref =
        spawn(fn ->
          LogContext.restore(snap)
          send(parent, {:meta, Logger.metadata()})
        end)

      assert_receive {:meta, meta}, 1000
      Process.exit(ref, :kill)

      assert Keyword.fetch!(meta, :work_id) == "parent-work"
    end
  end
end
