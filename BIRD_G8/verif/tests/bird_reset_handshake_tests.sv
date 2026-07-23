`ifndef BIRD_RESET_HANDSHAKE_TESTS_SV
`define BIRD_RESET_HANDSHAKE_TESTS_SV

class bird_base_test;
  bird_env env;
  string   test_name;

  function new(bird_env e, string name);
    env       = e;
    test_name = name;
  endfunction

  task run();
    $display("\n[TEST] ===== Starting: %s =====", test_name);
    env.scoreboard.clear();
    env.apply_reset(5);
    body();
    env.wrap_up();
    $display("[TEST] ===== Done: %s =====\n", test_name);
  endtask

  virtual task body(); endtask

  // Helper: wait N cycles
  task wait_cycles(int n);
    repeat(n) @(env.agent.driver.vif.driver_cb);
  endtask
endclass
// TP_001: reset_basic_test
class reset_basic_test extends bird_base_test;
  function new(bird_env e); super.new(e, "reset_basic_test"); endfunction
  task body();
    // Reset already applied in base run(), just check outputs deasserted
    // Assertions in tb_top verify this; nothing to send
    wait_cycles(5);
    $display("[TEST] Reset basic: outputs should be deasserted and drop_cnt=0");
  endtask
endclass
// TP_002: reset_during_local_test
class reset_during_local_test extends bird_base_test;
  function new(bird_env e); super.new(e, "reset_during_local_test"); endfunction
  task body();
    // Start sending a local packet then assert reset mid-way
    bird_transaction t = new(bird_transaction::LOCAL_VALID);
    t.payload_len = 8; t.payload = new[8];
    foreach (t.payload[i]) t.payload[i] = 8'hAA;
    fork
      env.send(t);
    join_none

    // Assert reset after 3 cycles
    wait_cycles(3);
    env.agent.driver.assert_reset();
    wait_cycles(2);
    env.agent.driver.deassert_reset();
    wait_cycles(5);
    $display("[TEST] Reset during local: packet should be discarded");
  endtask
endclass
// TP_003: reset_during_remote_test
class reset_during_remote_test extends bird_base_test;
  function new(bird_env e); super.new(e, "reset_during_remote_test"); endfunction
  task body();
    bird_transaction t = new(bird_transaction::REMOTE_VALID);
    t.traffic_type = 1; t.seq_num = 1; t.frag_num = 1;
    t.payload_len  = 4; t.payload = new[4];
    foreach (t.payload[i]) t.payload[i] = 8'hBB;
    fork env.send(t); join_none
    wait_cycles(3);
    env.agent.driver.assert_reset();
    wait_cycles(2);
    env.agent.driver.deassert_reset();
    wait_cycles(5);
    $display("[TEST] Reset during remote: fragments cleared, no remote output");
  endtask
endclass
// TP_004: input_handshake_basic_test
class input_handshake_basic_test extends bird_base_test;
  function new(bird_env e); super.new(e, "input_handshake_basic_test"); endfunction
  task body();
    seq_local_valid seq = new(env.agent.drv_mbx, env.scoreboard, 4);
    seq.body();
    wait_cycles(10);
    $display("[TEST] Input handshake: data accepted only when vld&rdy=1");
  endtask
endclass
// TP_037: local_backpressure_stability_test
class local_backpressure_stability_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "local_backpressure_stability_test");
  endfunction
  task body();
    // Deassert local_rdy to force backpressure
    env.agent.driver.set_local_rdy(1'b0);
    begin
      seq_local_valid seq = new(env.agent.drv_mbx, env.scoreboard, 4);
      seq.body();
    end
    wait_cycles(5);
    // Re-enable rdy - data should come through
    env.agent.driver.set_local_rdy(1'b1);
    wait_cycles(15);
    $display("[TEST] Local backpressure: data_local stable during backpressure");
  endtask
endclass
// TP_038: remote_backpressure_stability_test
class remote_backpressure_stability_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_backpressure_stability_test");
  endfunction
  task body();
    env.agent.driver.set_remote_rdy(1'b0);
    begin
      seq_remote_single_frag seq = new(env.agent.drv_mbx, env.scoreboard, 4);
      seq.body();
    end
    wait_cycles(5);
    env.agent.driver.set_remote_rdy(1'b1);
    wait_cycles(20);
    $display("[TEST] Remote backpressure: data_remote stable during backpressure");
  endtask
endclass
// TP_047: cfg_sampling_test
class cfg_sampling_test extends bird_base_test;
  function new(bird_env e); super.new(e, "cfg_sampling_test"); endfunction
  task body();
    seq_cfg_sampling seq = new(env.agent.drv_mbx, env.scoreboard);
    seq.body();
    wait_cycles(15);
  endtask
endclass
// TP_005: input_stability_backpressure_test
class input_stability_backpressure_test extends bird_base_test;
  function new(bird_env e); super.new(e, "input_stability_backpressure_test"); endfunction
  task body();
    // Assertion in tb_top checks data_in/cfg stability when in_vld=1 and in_rdy=0.
    seq_local_valid seq = new(env.agent.drv_mbx, env.scoreboard, 4);
    seq.body();
    wait_cycles(15);
    $display("[TEST][TP_005] Input stability under backpressure checked by assertion");
  endtask
endclass
// TP_006: local_output_handshake_test
class local_output_handshake_test extends bird_base_test;
  function new(bird_env e); super.new(e, "local_output_handshake_test"); endfunction
  task body();
    env.agent.driver.set_local_rdy(1'b0);
    begin
      seq_local_valid seq = new(env.agent.drv_mbx, env.scoreboard, 4);
      seq.body();
    end
    wait_cycles(5);
    env.agent.driver.set_local_rdy(1'b1);
    wait_cycles(20);
    $display("[TEST][TP_006] Local output transfers only when local_vld && local_rdy");
  endtask
endclass
// TP_007: remote_output_handshake_test
class remote_output_handshake_test extends bird_base_test;
  function new(bird_env e); super.new(e, "remote_output_handshake_test"); endfunction
  task body();
    env.agent.driver.set_remote_rdy(1'b0);
    begin
      seq_remote_single_frag seq = new(env.agent.drv_mbx, env.scoreboard, 4);
      seq.body();
    end
    wait_cycles(5);
    env.agent.driver.set_remote_rdy(1'b1);
    wait_cycles(25);
    $display("[TEST][TP_007] Remote output transfers only when remote_vld && remote_rdy");
  endtask
endclass
// TP_048: cfg_stability_during_fragment_test
class cfg_stability_during_fragment_test extends bird_base_test;
  function new(bird_env e); super.new(e, "cfg_stability_during_fragment_test"); endfunction
  task body();
    // Same protocol assertion checks cfg stability while transfer is pending.
    seq_local_valid seq = new(env.agent.drv_mbx, env.scoreboard, 8);
    seq.body();
    wait_cycles(20);
    $display("[TEST][TP_048] cfg stability during fragment checked by assertion");
  endtask
endclass


`endif // BIRD_RESET_HANDSHAKE_TESTS_SV
