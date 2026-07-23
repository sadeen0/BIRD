// ============================================================
// bird_remote_tests.sv
// BIRD split test group
// ============================================================
`ifndef BIRD_REMOTE_TESTS_SV
`define BIRD_REMOTE_TESTS_SV
// ============================================================
// TP_009: remote_classification_test
// ============================================================
class remote_classification_test extends bird_base_test;
  function new(bird_env e); super.new(e, "remote_classification_test"); endfunction
  task body();
    seq_remote_single_frag seq = new(env.agent.drv_mbx, env.scoreboard, 4);
    seq.body();
    wait_cycles(20);
  endtask
endclass
// ============================================================
// TP_019: remote_single_fragment_test
// ============================================================
class remote_single_fragment_test extends bird_base_test;
  function new(bird_env e); super.new(e, "remote_single_fragment_test"); endfunction
  task body();
    seq_remote_single_frag seq = new(env.agent.drv_mbx, env.scoreboard, 4);
    seq.body();
    wait_cycles(20);
  endtask
endclass
// ============================================================
// TP_020: remote_fragments_in_order_test
// ============================================================
class remote_fragments_in_order_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_fragments_in_order_test");
  endfunction
  task body();
    seq_remote_multi_frag_ordered seq =
      new(env.agent.drv_mbx, env.scoreboard, 3, 4);
    seq.body();
    wait_cycles(40);
  endtask
endclass
// ============================================================
// TP_021: remote_fragments_out_of_order_test
// ============================================================
class remote_fragments_out_of_order_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_fragments_out_of_order_test");
  endfunction
  task body();
    seq_remote_out_of_order seq = new(env.agent.drv_mbx, env.scoreboard);
    seq.body();
    wait_cycles(40);
  endtask
endclass
// ============================================================
// TP_023: remote_crc_regeneration_test
// ============================================================
class remote_crc_regeneration_test extends bird_base_test;
  function new(bird_env e); super.new(e, "remote_crc_regeneration_test"); endfunction
  task body();
    // 2 fragments - scoreboard will compute expected CRC over merged payload
    seq_remote_multi_frag_ordered seq =
      new(env.agent.drv_mbx, env.scoreboard, 2, 3);
    seq.body();
    wait_cycles(120);
  endtask
endclass
// ============================================================
// TP_044: remote_max_frag_num_test
// ============================================================
class remote_max_frag_num_test extends bird_base_test;
  function new(bird_env e); super.new(e, "remote_max_frag_num_test"); endfunction
  task body();
    // Send 5 fragments with frag_num 1..5 to test higher frag numbers
    seq_remote_multi_frag_ordered seq =
      new(env.agent.drv_mbx, env.scoreboard, 5, 2);
    seq.body();
    wait_cycles(60);
  endtask
endclass
// ============================================================
// TP_053: remote_cfg_not_transmitted_test
// ============================================================
class remote_cfg_not_transmitted_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_cfg_not_transmitted_test");
  endfunction
  task body();
    // Remote packet: scoreboard checks output has only payload+CRC words
    // (no cfg word - checked by word count == n_payload_words + 1)
    seq_remote_single_frag seq = new(env.agent.drv_mbx, env.scoreboard, 4);
    seq.body();
    wait_cycles(20);
    $display("[TEST] cfg_not_transmitted: remote output must have payload+CRC only");
  endtask
endclass

// ============================================================
// TP_012: local_invalid_frag_num_test
// SPEC/DUT NOTE: DUT drops local packets with FRAG_NUM != 1.
// The spec only says FRAG_NUM shall equal 1 for local traffic.
// We document observed DUT behavior (drop + increment drop_cnt).
// ============================================================
// TP_025: remote_same_seq_test
// ============================================================
class remote_same_seq_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_same_seq_test");
  endfunction
  task body();
    byte unsigned p1[] = '{8'h11, 8'h22, 8'h33};
    byte unsigned p2[] = '{8'h44, 8'h55, 8'h66};
    byte unsigned p3[] = '{8'h77, 8'h88, 8'h99};
    byte unsigned merged[] = '{8'h11,8'h22,8'h33,
                                8'h44,8'h55,8'h66,
                                8'h77,8'h88,8'h99};
    bird_transaction t1, t2, t3;

    t1 = new(bird_transaction::REMOTE_VALID);
    t1.traffic_type = 1; t1.seq_num = 1; t1.frag_num = 1;
    t1.payload_len  = 3; t1.payload = p1;

    t2 = new(bird_transaction::REMOTE_VALID);
    t2.traffic_type = 1; t2.seq_num = 1; t2.frag_num = 2;
    t2.payload_len  = 3; t2.payload = p2;

    t3 = new(bird_transaction::REMOTE_VALID);
    t3.traffic_type = 1; t3.seq_num = 1; t3.frag_num = 3;
    t3.payload_len  = 3; t3.payload = p3;

    env.scoreboard.expect_remote(merged);
    $display("[TEST][TP_025] Remote same SEQ_NUM=1 for 3 frags: accepted & merged");
    env.send(t1); env.send(t2); env.send(t3);
    wait_cycles(40);
  endtask
endclass

// ============================================================
// TP_030: remote_new_packet_before_complete_drop_test
// FRAG_NUM=1 arrives with new SEQ_NUM while previous incomplete
// ============================================================
// TP_030: remote_new_packet_before_complete_drop_test
// ============================================================
class remote_new_packet_before_complete_drop_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_new_packet_before_complete_drop_test");
  endfunction
  task body();
    // Start a 2-fragment packet with SEQ=1, only send frag 1
    bird_transaction t1 = new(bird_transaction::REMOTE_VALID);
    bird_transaction t2 = new(bird_transaction::REMOTE_VALID);

    t1.traffic_type = 1; t1.seq_num = 1; t1.frag_num = 1;
    t1.payload_len  = 2; t1.payload = new[2];
    t1.payload[0] = 8'hAA; t1.payload[1] = 8'hBB;

    // Now send frag_num=1 with a NEW seq_num=2 - previous incomplete packet drops
    t2.traffic_type = 1; t2.seq_num = 2; t2.frag_num = 1;
    t2.payload_len  = 2; t2.payload = new[2];
    t2.payload[0] = 8'hCC; t2.payload[1] = 8'hDD;

    // Previous incomplete packet (SEQ=1) should be dropped
    env.scoreboard.expect_drop(1);
    $display("[TEST][TP_030] New FRAG_NUM=1 with new SEQ before completion: prev dropped");
    env.send(t1);
    env.send(t2);
    wait_cycles(25);
  endtask
endclass

// ============================================================
// TP_031: remote_one_packet_at_time_test
// DUT cannot accumulate 2 packets simultaneously
// Interleaving fragments from 2 different SEQ_NUMs causes drop
// ============================================================
// TP_031: remote_one_packet_at_time_test
// ============================================================
class remote_one_packet_at_time_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_one_packet_at_time_test");
  endfunction
  task body();
    // Frag 1 of SEQ=1
    bird_transaction a1 = new(bird_transaction::REMOTE_VALID);
    bird_transaction b1 = new(bird_transaction::REMOTE_VALID);
    bird_transaction a2 = new(bird_transaction::REMOTE_VALID);

    a1.traffic_type = 1; a1.seq_num = 1; a1.frag_num = 1;
    a1.payload_len  = 2; a1.payload = new[2];
    a1.payload[0] = 8'h01; a1.payload[1] = 8'h02;

    // Frag 1 of SEQ=2 (interleaved - different packet)
    b1.traffic_type = 1; b1.seq_num = 2; b1.frag_num = 1;
    b1.payload_len  = 2; b1.payload = new[2];
    b1.payload[0] = 8'h03; b1.payload[1] = 8'h04;

    // Frag 2 of SEQ=1 (comes after SEQ=2 frag started)
    a2.traffic_type = 1; a2.seq_num = 1; a2.frag_num = 2;
    a2.payload_len  = 2; a2.payload = new[2];
    a2.payload[0] = 8'h05; a2.payload[1] = 8'h06;

    // One of the packets will be dropped due to interleaving
    env.scoreboard.expect_drop(1);
    $display("[TEST][TP_031] Interleaved SEQ=1 and SEQ=2: one packet dropped");
    env.send(a1); env.send(b1); env.send(a2);
    wait_cycles(120);
  endtask
endclass

// ============================================================
// TP_036: silent_drop_no_output_test
// Dropped packets must NOT produce any local or remote output
// ============================================================
// TP_050: remote_output_32bit_packing_test
// ============================================================
class remote_output_32bit_packing_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_output_32bit_packing_test");
  endfunction
  task body();
    // Send 4 known bytes so we can predict exact 32-bit word value
    // bytes: AA BB CC DD -> word: 32'hDDCCBBAA (little-endian)
    bird_transaction t = new(bird_transaction::REMOTE_VALID);
    t.traffic_type = 1; t.seq_num = 1; t.frag_num = 1;
    t.payload_len  = 4;
    t.payload      = new[4];
    t.payload[0] = 8'hAA;
    t.payload[1] = 8'hBB;
    t.payload[2] = 8'hCC;
    t.payload[3] = 8'hDD;
    // Scoreboard will verify word = {DD,CC,BB,AA} packing
    env.scoreboard.expect_remote(t.payload);
    $display("[TEST][TP_050] 32-bit packing: AA BB CC DD -> word[7:0]=AA etc.");
    env.send(t);
    wait_cycles(20);
  endtask
endclass

// ============================================================
// TP_051: local_output_width_test
// Local output must appear byte-by-byte on 8-bit data_local
// ============================================================
// TP_052: remote_duplicate_fragment_test
// ============================================================
class remote_duplicate_fragment_test extends bird_base_test;
  function new(bird_env e);
    super.new(e, "remote_duplicate_fragment_test");
  endfunction
  task body();
    // Send FRAG_NUM=1 twice for SEQ=1, then FRAG_NUM=2
    bird_transaction t1a = new(bird_transaction::REMOTE_VALID);
    bird_transaction t1b = new(bird_transaction::REMOTE_VALID);
    bird_transaction t2 = new(bird_transaction::REMOTE_VALID);

    t1a.traffic_type = 1; t1a.seq_num = 1; t1a.frag_num = 1;
    t1a.payload_len  = 2; t1a.payload = new[2];
    t1a.payload[0] = 8'hAA; t1a.payload[1] = 8'hBB;

    t1b.traffic_type = 1; t1b.seq_num = 1; t1b.frag_num = 1; // DUPLICATE
    t1b.payload_len  = 2; t1b.payload = new[2];
    t1b.payload[0] = 8'hCC; t1b.payload[1] = 8'hDD;

    t2.traffic_type = 1; t2.seq_num = 1; t2.frag_num = 2;
    t2.payload_len  = 2; t2.payload = new[2];
    t2.payload[0] = 8'hEE; t2.payload[1] = 8'hFF;

    $display("[TEST][TP_052] Duplicate FRAG_NUM=1: behavior not defined in spec");
    $display("[TEST][TP_052] Observing DUT behavior - not asserting expected output");
    // We do NOT call expect_remote or expect_drop here
    // The test only observes and reports what the DUT does
    env.send(t1a);
    env.send(t1b);
    env.send(t2);
    wait_cycles(120);
    $display("[TEST][TP_052] Done - check simulation log for DUT behavior");
  endtask
endclass
// ============================================================
// TP_022: remote_reassembly_test
// ============================================================
class remote_reassembly_test extends bird_base_test;
  function new(bird_env e); super.new(e, "remote_reassembly_test"); endfunction
  task body();
    seq_remote_multi_frag_ordered seq = new(env.agent.drv_mbx, env.scoreboard, 3, 2);
    seq.body();
    wait_cycles(35);
    $display("[TEST][TP_022] Remote fragments reassembled into merged payload");
  endtask
endclass
// ============================================================
// TP_024: remote_crc_not_forwarded_test
// ============================================================
class remote_crc_not_forwarded_test extends bird_base_test;
  function new(bird_env e); super.new(e, "remote_crc_not_forwarded_test"); endfunction
  task body();
    bird_transaction t1, t2;
    byte unsigned merged[];

    merged = new[4];
    merged[0] = 8'hAA; merged[1] = 8'hBB;
    merged[2] = 8'hCC; merged[3] = 8'hDD;

    t1 = new(bird_transaction::REMOTE_VALID);
    t1.traffic_type = 1; t1.seq_num = 1; t1.frag_num = 1;
    t1.payload_len = 2; t1.payload = new[2];
    t1.payload[0] = 8'hAA; t1.payload[1] = 8'hBB;

    t2 = new(bird_transaction::REMOTE_VALID);
    t2.traffic_type = 1; t2.seq_num = 1; t2.frag_num = 2;
    t2.payload_len = 2; t2.payload = new[2];
    t2.payload[0] = 8'hCC; t2.payload[1] = 8'hDD;

    env.scoreboard.expect_remote(merged);
    env.send(t1);
    env.send(t2);
    wait_cycles(35);
    $display("[TEST][TP_024] Remote final CRC should be regenerated over merged payload");
  endtask
endclass


`endif // BIRD_REMOTE_TESTS_SV
