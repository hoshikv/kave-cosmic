package vendor.hoshikv.cosmic;

@VintfStability
interface ICosmic {
    // Transaction 1: Returns current CosmicState serialized as JSON.
    String getStateJson();

    // Transaction 2: Applies a CosmicAction JSON payload, syncs hardware, persists state, and returns updated CosmicState JSON.
    String applyActionJson(in String actionJson);

    // Transaction 3: Reads live telemetry (CPU%, GPU%, board/display temps, sconfig, frozen procs) as JSON.
    String getTelemetryJson();

    // Transaction 4: Reads user freezer whitelist entries (newline-separated).
    String getFreezerWhitelist();

    // Transaction 5: Writes user freezer whitelist entries (newline-separated).
    int setFreezerWhitelist(in String entries);
}
