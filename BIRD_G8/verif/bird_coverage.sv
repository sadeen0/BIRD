// bird_coverage.sv
// BIRD Functional Coverage

class bird_coverage;

  // Virtual interface for sampling
  virtual bird_if.monitor_mp vif;

  // Sampled signals (updated each cycle)
  logic        traffic_type;
  logic [7:0]  payload_len;
  logic [4:0]  frag_num;
  logic [4:0]  seq_num;
  logic [6:0]  reserved_7_1;
  logic [2:0]  reserved_23_21;
  logic [2:0]  reserved_31_29;
  logic        local_vld;
  logic        local_rdy;
  logic        remote_vld;
  logic        remote_rdy;
  logic        in_vld;
  logic        in_rdy;
  logic        rst_n;

  // Covergroup: Traffic type
  covergroup cg_traffic_type;
    cp_type: coverpoint traffic_type {
      bins local_traffic  = {1'b0};
      bins remote_traffic = {1'b1};
    }
  endgroup

  // Covergroup: Payload length
  covergroup cg_payload_len;
    cp_len: coverpoint payload_len {
      bins len_zero    = {8'd0};
      bins len_min     = {8'd1};
      bins len_normal  = {[8'd2 : 8'd254]};
      bins len_max     = {8'd255};
    }
  endgroup

  // Covergroup: Fragment number
  covergroup cg_frag_num;
    cp_frag: coverpoint frag_num {
      bins frag_zero    = {5'd0};
      bins frag_one     = {5'd1};
      bins frag_mid     = {[5'd2 : 5'd30]};
      bins frag_max     = {5'd31};
    }
  endgroup

  // Covergroup: Sequence number
  covergroup cg_seq_num;
    cp_seq: coverpoint seq_num {
      bins seq_zero  = {5'd0};
      bins seq_min   = {5'd1};
      bins seq_mid   = {[5'd2 : 5'd30]};
      bins seq_max   = {5'd31};
    }
  endgroup

  // Covergroup: Reserved bits
  covergroup cg_reserved;
    cp_res_7_1: coverpoint reserved_7_1 {
      bins all_zero    = {7'd0};
      bins non_zero    = {[7'd1 : 7'd127]};
    }
    cp_res_23_21: coverpoint reserved_23_21 {
      bins all_zero    = {3'd0};
      bins non_zero    = {[3'd1 : 3'd7]};
    }
    cp_res_31_29: coverpoint reserved_31_29 {
      bins all_zero    = {3'd0};
      bins non_zero    = {[3'd1 : 3'd7]};
    }
  endgroup

  // Covergroup: Backpressure scenarios
  covergroup cg_backpressure;
    cp_in_bp: coverpoint in_rdy {
      bins rdy_high = {1'b1};
      bins rdy_low  = {1'b0};
    }
    cp_local_bp: coverpoint local_rdy {
      bins rdy_high = {1'b1};
      bins rdy_low  = {1'b0};
    }
    cp_remote_bp: coverpoint remote_rdy {
      bins rdy_high = {1'b1};
      bins rdy_low  = {1'b0};
    }
    // Cross: local valid with backpressure
    cx_local_bp: cross local_vld, local_rdy;
    // Cross: remote valid with backpressure
    cx_remote_bp: cross remote_vld, remote_rdy;
  endgroup

  // Covergroup: Reset scenarios
  covergroup cg_reset;
    cp_rst: coverpoint rst_n {
      bins in_reset    = {1'b0};
      bins normal_op   = {1'b1};
    }
    // Reset while local valid
    cx_rst_local:  cross rst_n, local_vld;
    // Reset while remote valid
    cx_rst_remote: cross rst_n, remote_vld;
    // Reset while input valid
    cx_rst_in:     cross rst_n, in_vld;
  endgroup

  // Covergroup: Traffic type cross with frag number
  covergroup cg_traffic_x_frag;
    cp_type: coverpoint traffic_type {
      bins local_t  = {1'b0};
      bins remote_t = {1'b1};
    }
    cp_frag: coverpoint frag_num {
      bins frag_zero = {5'd0};
      bins frag_one  = {5'd1};
      bins frag_mid  = {[5'd2:5'd30]};
      bins frag_max  = {5'd31};
    }
    cx_type_frag: cross cp_type, cp_frag;
  endgroup

  // Constructor - instantiate covergroups
  function new(virtual bird_if.monitor_mp vif);
    this.vif         = vif;
    cg_traffic_type  = new();
    cg_payload_len   = new();
    cg_frag_num      = new();
    cg_seq_num       = new();
    cg_reserved      = new();
    cg_backpressure  = new();
    cg_reset         = new();
    cg_traffic_x_frag = new();
  endfunction

  // Run: sample covergroups every cycle when transaction active
  task run();
    forever begin
      @(vif.monitor_cb);

      // Update sampled values from interface
      rst_n         = vif.monitor_cb.rst_n;
      local_vld     = vif.monitor_cb.local_vld;
      local_rdy     = vif.monitor_cb.local_rdy;
      remote_vld    = vif.monitor_cb.remote_vld;
      remote_rdy    = vif.monitor_cb.remote_rdy;
      in_vld        = vif.monitor_cb.in_vld;
      in_rdy        = vif.monitor_cb.in_rdy;

      // Sample cfg fields only on first payload byte (in_vld & in_rdy)
      if (vif.monitor_cb.in_vld && vif.monitor_cb.in_rdy) begin
        traffic_type   = vif.monitor_cb.cfg[0];
        payload_len    = vif.monitor_cb.cfg[15:8];
        frag_num       = vif.monitor_cb.cfg[20:16];
        seq_num        = vif.monitor_cb.cfg[28:24];
        reserved_7_1   = vif.monitor_cb.cfg[7:1];
        reserved_23_21 = vif.monitor_cb.cfg[23:21];
        reserved_31_29 = vif.monitor_cb.cfg[31:29];

        // Sample cfg-based covergroups
        cg_traffic_type.sample();
        cg_payload_len.sample();
        cg_frag_num.sample();
        cg_seq_num.sample();
        cg_reserved.sample();
        cg_traffic_x_frag.sample();
      end

      // Sample protocol covergroups every cycle
      cg_backpressure.sample();
      cg_reset.sample();
    end
  endtask

  // Report coverage
  function void report();
    $display("");
    $display("======================================");
    $display("  FUNCTIONAL COVERAGE REPORT");
    $display("  cg_traffic_type   : %0.1f%%", cg_traffic_type.get_coverage());
    $display("  cg_payload_len    : %0.1f%%", cg_payload_len.get_coverage());
    $display("  cg_frag_num       : %0.1f%%", cg_frag_num.get_coverage());
    $display("  cg_seq_num        : %0.1f%%", cg_seq_num.get_coverage());
    $display("  cg_reserved       : %0.1f%%", cg_reserved.get_coverage());
    $display("  cg_backpressure   : %0.1f%%", cg_backpressure.get_coverage());
    $display("  cg_reset          : %0.1f%%", cg_reset.get_coverage());
    $display("  cg_traffic_x_frag : %0.1f%%", cg_traffic_x_frag.get_coverage());
    $display("  TOTAL             : %0.1f%%", $get_coverage());
    $display("======================================");
    $display("");
  endfunction

endclass : bird_coverage
