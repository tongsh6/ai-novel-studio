import { WorkbenchScreen } from "./components/workbench/WorkbenchScreen";
import { ReadingScreen } from "./components/reading/ReadingScreen";
import { useAppStore } from "./lib/store";

function App() {
  const mode = useAppStore((state) => state.mode);

  return (
    <>
      <div hidden={mode !== "workbench"}>
        <WorkbenchScreen />
      </div>
      {mode === "reading" && <ReadingScreen />}
    </>
  );
}

export default App;
