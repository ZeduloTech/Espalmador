# Brownout Detector (BOD)

## 1. Schematic Location

Open the main schematic in xschem:

`xschem/BOD_test.sch`

The schematic `BOD_test.sch` contains the Brownout Detector design and provides access to the associated simulation testbench.

## 2. Running the Testbench

Open `BOD_test.sch` in xschem and locate the transient simulation testbench associated with the BOD circuit. Open and run the testbench to evaluate the detector's response to a short supply-voltage drop.

## 3. Changing the Supply-drop Voltage

To test different brownout conditions, locate the `VVDD` voltage source in the testbench.
The supply waveform is defined using a (PWL) source. Change the voltage drop values in this statement to test different supply dips.

Suggested drop levels:

- 0.0 V --> full power collapse
- 0.3 V
- 0.6 V
- 0.9 V
- 1.2 V
- 1.5 V

For example, to simulate a drop to 0.3 V:

```spice
VVDD VDD 0 PWL(0 3.3V 100n 3.3V 100.1n 0.3V 120.1n 0.3V 120.2n 3.3V 400n 3.3V)
```

Change both occurrences of the voltage drop in the PWL statement so that the supply remains at the selected drop level for the intended duration.

## 4. Measurements

The testbench is intended to report the following measurements:

- `v_reset_min` — minimum voltage at `RESET` during brownout events.
- `v_ctrl_min` — minimum voltage at the internal control node `V_ctrl`.
- `reaction_delay` — time taken for the active-LOW reset to assert after the supply falls below the 2.77 V cutoff voltage threshold. Target: less than 10 ns.
- `release_delay` — time taken for the reset to return HIGH after the supply recovers above 2.77 V. Target: approximately 26–80 ns extension.
- `pulse_width` — total duration of the active-LOW reset pulse.

*The procedure described in Steps 1 to 4 can also be used to verify the detector's response to a short supply-voltage drop using the post-layout PEX simulation.*

To run the layout PEX simulation, open the testbench in xschem:

`xschem/brownout_pex_tb.sch`

Follow Steps 1 to 4 above to configure and run the simulation.

Compare the measured results with the targets in `results/Short_voltage_drop_duration.pdf` for each supply condition tested, for both the schematic-level and layout PEX simulations.

## 5. Release Package and Top-Level LVS Verification

The `bod_release_v/` directory contains the deliverables and reference files for the Brownout Detector layout.

The `bod_release_v` directory is organized into three subdirectories:

- `gds/` — Contains the final GDSII layout intended for fabrication.
- `lef/` — Contains the LEF abstract of the brownout detector. It provides the physical-design information required for Place and Route (P&R), supporting integration with foundry physical-design automation tools and workflows.
- `layout/` — Contains the GDS layout and corresponding schematic SPICE netlist used for top-level LVS verification.

### Running Top-Level LVS in KLayout

1. Open `bod_release_v/layout/brownout.gds` in KLayout.
2. Ensure that `brownout.spice` is present in the same directory.
3. Navigate to **Run KLayout LVS**.
4. Execute the LVS check.
5. Wait a few seconds for the verification process to complete and display the results.

KLayout automatically locates the corresponding schematic SPICE netlist when both files are present in the same directory. It then compares the physical layout against the schematic reference and reports the LVS verification results.
