// ============================================================
// bird_if.sv
// BIRD Interface with Clocking Blocks
// ENCS5337 - Chip Design Verification
// ============================================================

interface bird_if (input logic clk);

  // ----------------------------------------------------------
  // Signals
  // ----------------------------------------------------------
  logic        rst_n;

  // Input interface (Producer -> BIRD)
  logic        in_vld;
  logic        in_rdy;
  logic [7:0]  data_in;
  logic [31:0] cfg;

  // Status output
  logic [15:0] drop_cnt;

  // Local output interface
  logic        local_vld;
  logic        local_rdy;
  logic [7:0]  data_local;

  // Remote output interface
  logic        remote_vld;
  logic        remote_rdy;
  logic [31:0] data_remote;

  // ----------------------------------------------------------
  // Clocking block - Driver (testbench drives DUT inputs)
  // ----------------------------------------------------------
  clocking driver_cb @(posedge clk);
    default input  #1step;
    default output #1;

    output rst_n;
    output in_vld;
    output data_in;
    output cfg;
    output local_rdy;
    output remote_rdy;

    input  in_rdy;
    input  drop_cnt;
    input  local_vld;
    input  data_local;
    input  remote_vld;
    input  data_remote;
  endclocking

  // ----------------------------------------------------------
  // Clocking block - Monitor (testbench observes all signals)
  // ----------------------------------------------------------
  clocking monitor_cb @(posedge clk);
    default input #1step;

    input  rst_n;
    input  in_vld;
    input  in_rdy;
    input  data_in;
    input  cfg;
    input  drop_cnt;
    input  local_vld;
    input  local_rdy;
    input  data_local;
    input  remote_vld;
    input  remote_rdy;
    input  data_remote;
  endclocking

  // ----------------------------------------------------------
  // Modport definitions
  // ----------------------------------------------------------
  modport driver_mp  (clocking driver_cb,  input clk);
  modport monitor_mp (clocking monitor_cb, input clk);

endinterface : bird_if
