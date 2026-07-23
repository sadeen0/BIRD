// ============================================================
// bird_assertions.sv
// BIRD Protocol Assertions
// ENCS5337 - Chip Design Verification
// ============================================================

module bird_assertions (
  
  input logic        clk,
  input logic        rst_n,

  input logic        in_vld,
  input logic        in_rdy,
  input logic [7:0]  data_in,
  input logic [31:0] cfg,

  input logic        local_vld,
  input logic        local_rdy,
  input logic [7:0]  data_local,

  input logic        remote_vld,
  input logic        remote_rdy,
  input logic [31:0] data_remote,

  input logic [15:0] drop_cnt
);

  // ==========================================================
  // Input Handshake Assertions
  // ==========================================================

  // Valid must remain asserted until accepted
  property p_input_transfer;
    @(posedge clk) disable iff (!rst_n)
      (in_vld && !in_rdy) |=> in_vld;
  endproperty

  a_input_transfer:
    assert property (p_input_transfer)
    else $error("[ASSERT] input valid dropped before ready");

  // data_in must remain stable while blocked
  property p_input_data_stable_when_blocked;
    @(posedge clk) disable iff (!rst_n)
      (in_vld && !in_rdy) |=> $stable(data_in);
  endproperty

  a_input_data_stable_when_blocked:
    assert property (p_input_data_stable_when_blocked)
    else $error("[ASSERT] data_in changed while in_vld=1 and in_rdy=0");

  // cfg must remain stable while blocked
  property p_input_cfg_stable_when_blocked;
    @(posedge clk) disable iff (!rst_n)
      (in_vld && !in_rdy) |=> $stable(cfg);
  endproperty

  a_input_cfg_stable_when_blocked:
    assert property (p_input_cfg_stable_when_blocked)
    else $error("[ASSERT] cfg changed while in_vld=1 and in_rdy=0");

  // ==========================================================
  // Local Output Assertions
  // ==========================================================

  property p_local_stable_when_blocked;
    @(posedge clk) disable iff (!rst_n)
      (local_vld && !local_rdy)
      |=>
      ($stable(data_local) && $stable(local_vld));
  endproperty

  a_local_stable_when_blocked:
    assert property (p_local_stable_when_blocked)
    else $error("[ASSERT] data_local changed during local backpressure");

  // ==========================================================
  // Remote Output Assertions
  // ==========================================================

  property p_remote_stable_when_blocked;
    @(posedge clk) disable iff (!rst_n)
      (remote_vld && !remote_rdy)
      |=>
      ($stable(data_remote) && $stable(remote_vld));
  endproperty

  a_remote_stable_when_blocked:
    assert property (p_remote_stable_when_blocked)
    else $error("[ASSERT] data_remote changed during remote backpressure");

  // ==========================================================
  // Reset Assertions
  // ==========================================================

  property p_reset_local_vld;
    @(posedge clk)
      !rst_n |-> !local_vld;
  endproperty

  a_reset_local_vld:
    assert property (p_reset_local_vld)
    else $error("[ASSERT] local_vld active during reset");

  property p_reset_remote_vld;
    @(posedge clk)
      !rst_n |-> !remote_vld;
  endproperty

  a_reset_remote_vld:
    assert property (p_reset_remote_vld)
    else $error("[ASSERT] remote_vld active during reset");

  property p_drop_cnt_zero_during_reset;
    @(posedge clk)
      !rst_n |-> (drop_cnt == 16'd0);
  endproperty

  a_drop_cnt_zero_during_reset:
    assert property (p_drop_cnt_zero_during_reset)
    else $error("[ASSERT] drop_cnt not zero during reset");

  property p_reset_clears_outputs;
    @(posedge clk)
      !rst_n |-> (!local_vld && !remote_vld);
  endproperty

  a_reset_clears_outputs:
    assert property (p_reset_clears_outputs)
    else $error("[ASSERT] outputs not cleared during reset");

  // ==========================================================
  // Remote Output Checks
  // ==========================================================

  // cfg word should never appear directly on remote output
  property p_cfg_not_on_remote_output;
    @(posedge clk) disable iff (!rst_n)
      remote_vld |-> (data_remote != cfg);
  endproperty

  a_cfg_not_on_remote_output:
    assert property (p_cfg_not_on_remote_output)
    else $warning("[ASSERT] data_remote matched cfg value");

endmodule