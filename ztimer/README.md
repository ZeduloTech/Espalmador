# zTimer
Overview:
 * Top-level integration of the clock-based timer (clk_timer), three
 * pulse-shrinking Time-to-Digital Converter (psTDC) implementations,
 * and an SPI interface for accessing and clearing measurement registers.
 
 The design includes:
 # clk_timer:
 *    Receives the input clock and controls the measurement sequence.
 *    Start and stop events are triggered on the falling edge of their respective control signals. The timer records the elapsed count between the two events.
 
 # 2. cla_counter24bit:
 *    A 24-bit Carry-look-ahead adder that handles the counting logic of the timer
 
 # 3. Uncompensated psTDC:
 *    A pulse-shrinking TDC implementation with a resolution of approximately 32.5 ps.
 
 # 4. Compensated psTDC:
 *    A compensated pulse-shrinking TDC implementation with a resolution of approximately 22.7 ps.
 
 # 5. Improved digital TDC:
 *    An improved digital implementation with a resolution of approximately 28 ps. Its glue-layer output is ANDed with the external pulse (extpulse) to support direct testing.
 
 Each TDC implementation incorporates its own glue-layer logic, which
 translates the timer control events into the active-low pulse required by the TDC.
 
 # 5. SPI interface:
 *    Provides access to the measurement registers, allowing stored measurement results to be read and cleared.
 * The three TDC implementations operate alongside the timer to support comparison and evaluation of their respective measurement resolutions.
 



 


