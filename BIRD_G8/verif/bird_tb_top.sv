// bird_tb_top.sv
// BIRD Testbench Top Module
// ENCS5337 - Chip Design Verification

`timescale 1ns/1ps

`include "bird_if.sv"
`include "bird_assertions.sv"
`include "bird_tests.sv"

module bird_tb_top;

  // Clock generation
  logic clk;
  initial clk = 0;
  always #5 clk = ~clk;  // 100 MHz

  // Interface instantiation
  bird_if dut_if (.clk(clk));


  // DUT instantiation
  bird dut (
    .clk        (clk),
    .rst_n      (dut_if.rst_n),
    .in_vld     (dut_if.in_vld),
    .in_rdy     (dut_if.in_rdy),
    .data_in    (dut_if.data_in),
    .cfg        (dut_if.cfg),
    .drop_cnt   (dut_if.drop_cnt),
    .local_vld  (dut_if.local_vld),
    .local_rdy  (dut_if.local_rdy),
    .data_local (dut_if.data_local),
    .remote_vld (dut_if.remote_vld),
    .remote_rdy (dut_if.remote_rdy),
    .data_remote(dut_if.data_remote)
  );

  bird_assertions assertions_inst (
  .clk         (clk),
  .rst_n       (dut_if.rst_n),

  .in_vld      (dut_if.in_vld),
  .in_rdy      (dut_if.in_rdy),
  .data_in     (dut_if.data_in),
  .cfg         (dut_if.cfg),

  .local_vld   (dut_if.local_vld),
  .local_rdy   (dut_if.local_rdy),
  .data_local  (dut_if.data_local),

  .remote_vld  (dut_if.remote_vld),
  .remote_rdy  (dut_if.remote_rdy),
  .data_remote (dut_if.data_remote),

  .drop_cnt    (dut_if.drop_cnt)
);

  // ----------------------------------------------------------
  // Environment
  // ----------------------------------------------------------
  bird_env env;
 
  // =================== MAIN TEST PROGRAM ===================
  initial begin
    // Initialize interface signals
    dut_if.rst_n      = 1'b0;
    dut_if.in_vld     = 1'b0;
    dut_if.data_in    = 8'h00;
    dut_if.cfg        = 32'h0;
    dut_if.local_rdy  = 1'b1;
    dut_if.remote_rdy = 1'b1;

    // Create environment
    env = new(dut_if.driver_mp, dut_if.monitor_mp);
    env.run();

    // Release reset
    @(posedge clk);
    dut_if.rst_n = 1'b1;

    $display("\n============================================");
    $display("  BIRD Verification - ENCS5337");
    $display("  Starting Test Regression");
    $display("============================================\n");


    // --------------------------------------------------
    // Group 1: Reset Tests
    // --------------------------------------------------
    begin
      reset_basic_test t; t = new(env);
      t.run();
    end
    begin
      reset_during_local_test t; t = new(env);
      t.run();
    end
    begin
      reset_during_remote_test t; t = new(env);
      t.run();
    end

    // --------------------------------------------------
    // Group 2: Handshake and Stability Tests
    // --------------------------------------------------
    begin
      input_handshake_basic_test t; t = new(env);
      t.run();
    end
    begin
      local_backpressure_stability_test t; t = new(env);
      t.run();
    end
    begin
      remote_backpressure_stability_test t; t = new(env);
      t.run();
    end
    begin
      cfg_sampling_test t; t = new(env);
      t.run();
    end

    // --------------------------------------------------
    // Group 3: Local Traffic Tests
    // --------------------------------------------------
    begin
      local_classification_test t; t = new(env);
      t.run();
    end
    begin
      local_forwarding_test t; t = new(env);
      t.run();
    end
    begin
      payload_len_min_test t; t = new(env);
      t.run();
    end
    begin
      payload_len_max_test t; t = new(env);
      t.run();
    end
    begin
      local_crc_forward_test t; t = new(env);
      t.run();
    end

    // --------------------------------------------------
    // Group 4: Remote Traffic Tests
    // --------------------------------------------------
    begin
      remote_classification_test t; t = new(env);
      t.run();
    end
    begin
      remote_single_fragment_test t; t = new(env);
      t.run();
    end
    begin
      remote_fragments_in_order_test t; t = new(env);
      t.run();
    end
    begin
      remote_fragments_out_of_order_test t; t = new(env);
      t.run();
    end
    begin
      remote_crc_regeneration_test t; t = new(env);
      t.run();
    end
    begin
      remote_max_frag_num_test t; t = new(env);
      t.run();
    end
    begin
      remote_cfg_not_transmitted_test t; t = new(env);
      t.run();
    end

    // --------------------------------------------------
    // Group 5: Drop Tests
    // --------------------------------------------------
    begin
      payload_len_zero_drop_test t; t = new(env);
      t.run();
    end
    begin
      reserved_bits_drop_test t; t = new(env);
      t.run();
    end
    begin
      local_seq_zero_drop_test t; t = new(env);
      t.run();
    end
    begin
      remote_frag_zero_drop_test t; t = new(env);
      t.run();
    end
    begin
      remote_mismatched_seq_drop_test t; t = new(env);
      t.run();
    end
    begin
      remote_missing_fragment_drop_test t; t = new(env);
      t.run();
    end

    // --------------------------------------------------
    // Group 6: Drop Counter Tests
    // --------------------------------------------------
    begin
      drop_count_once_per_packet_test t; t = new(env);
      t.run();
    end
    begin
      drop_count_success_no_change_test t; t = new(env);
      t.run();
    end
    begin
      drop_count_multiple_drops_test t; t = new(env);
      t.run();
    end
    begin
      drop_count_wraparound_test t; t = new(env);
      t.run();
    end

    // --------------------------------------------------
    // Group 8: Coverage Closure Tests
    // --------------------------------------------------
    begin
      coverage_reserved_upper_test t; t = new(env);
      t.run();
    end
    begin
      coverage_seq_frag_max_test t; t = new(env);
      t.run();
    end


    // --------------------------------------------------
    // Group 7: Random and Regression Tests
    // --------------------------------------------------
    begin
      random_local_packets_test t; t = new(env);
      t.run();
    end
    begin
      random_remote_packets_test t; t = new(env);
      t.run();
    end
    begin
      mixed_local_remote_test t; t = new(env);
      t.run();
    end
    begin
      mixed_valid_invalid_test t; t = new(env);
      t.run();
    end



    // --------------------------------------------------
    // Extra implemented tests not previously in regression
    // --------------------------------------------------
    begin
      local_invalid_frag_num_test t; t = new(env);
      t.run();
    end
    begin
      local_valid_seq_test t; t = new(env);
      t.run();
    end
    begin
      max_seq_num_test t; t = new(env);
      t.run();
    end
    begin
      min_seq_num_test t; t = new(env);
      t.run();
    end
    begin
      local_output_width_test t; t = new(env);
      t.run();
    end
    begin
      remote_same_seq_test t; t = new(env);
      t.run();
    end
    begin
      remote_new_packet_before_complete_drop_test t; t = new(env);
      t.run();
    end
    begin
      remote_one_packet_at_time_test t; t = new(env);
      t.run();
    end
    begin
      remote_output_32bit_packing_test t; t = new(env);
      t.run();
    end
    begin
      remote_duplicate_fragment_test t; t = new(env);
      t.run();
    end
    begin
      silent_drop_no_output_test t; t = new(env);
      t.run();
    end


    // --------------------------------------------------
    // Added missing Test Plan tests
    // --------------------------------------------------
    begin
      input_stability_backpressure_test t; t = new(env);
      t.run();
    end
    begin
      local_output_handshake_test t; t = new(env);
      t.run();
    end
    begin
      remote_output_handshake_test t; t = new(env);
      t.run();
    end
    begin
      cfg_stability_during_fragment_test t; t = new(env);
      t.run();
    end
    begin
      local_single_fragment_test t; t = new(env);
      t.run();
    end
    begin
      remote_reassembly_test t; t = new(env);
      t.run();
    end
    begin
      remote_crc_not_forwarded_test t; t = new(env);
      t.run();
    end
    begin
      remote_seq_zero_drop_test t; t = new(env);
      t.run();
    end
    begin
      random_invalid_packets_test t; t = new(env);
      t.run();
    end



    begin
      code_cov_remote_backpressure_test t; t = new(env);
      t.run();
    end


    begin
      code_cov_remote_seq_frag_variants_test t; t = new(env);
      t.run();
    end


    begin
      code_cov_high_seq_low_frag_test t; t = new(env);
      t.run();
    end
    begin
      code_cov_payload_boundary_test t; t = new(env);
      t.run();
    end

    begin
      coverage_100_closure_test t; t = new(env);
      t.run();
    end

    // --------------------------------------------------
    // Final report
    // --------------------------------------------------
    $display("\n============================================");
    $display("  REGRESSION COMPLETE");
    $display("============================================\n");

    #100;
    $finish;
  end

  // ----------------------------------------------------------
  // Timeout watchdog (prevent infinite simulation)
  // ----------------------------------------------------------
  initial begin
    #5_000_000;
    $error("[TIMEOUT] Simulation exceeded 5ms limit");
    $finish;
  end

endmodule : bird_tb_top