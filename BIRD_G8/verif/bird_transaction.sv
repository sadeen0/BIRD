// ============================================================
// bird_transaction.sv
// BIRD Sequence Item (Transaction)

`ifndef BIRD_TRANSACTION_SV
`define BIRD_TRANSACTION_SV

class bird_transaction;

  // ----------------------------------------------------------
  // cfg fields (broken out for easy randomization)
  // ----------------------------------------------------------
  rand bit         traffic_type;    // cfg[0]:    0=local, 1=remote
  rand bit [6:0]   reserved_7_1;   // cfg[7:1]:  must be 0
  rand bit [7:0]   payload_len;    // cfg[15:8]: 1..255
  rand bit [4:0]   frag_num;       // cfg[20:16]:fragment number 1..31
  rand bit [2:0]   reserved_23_21; // cfg[23:21]:must be 0
  rand bit [4:0]   seq_num;        // cfg[28:24]:sequence number 1..31
  rand bit [2:0]   reserved_31_29; // cfg[31:29]:must be 0

  // ----------------------------------------------------------
  // Payload bytes (dynamic array, sized by payload_len)
  // ----------------------------------------------------------
  rand byte unsigned payload[];

  // ----------------------------------------------------------
  // CRC bytes (2 bytes, set by driver based on payload)
  // ----------------------------------------------------------
  bit [7:0] crc_bytes[2];

  // ----------------------------------------------------------
  // Transaction type helpers
  // ----------------------------------------------------------
  typedef enum { LOCAL_VALID, REMOTE_VALID, INVALID_DROP } trans_kind_e;
  trans_kind_e kind;

  // ----------------------------------------------------------
  // Constraints: VALID local packet
  // ----------------------------------------------------------
  constraint c_valid_local {
    if (kind == LOCAL_VALID) {
      traffic_type    == 1'b0;
      reserved_7_1    == 7'd0;
      reserved_23_21  == 3'd0;
      reserved_31_29  == 3'd0;
      payload_len     inside {[1:255]};
      frag_num        == 5'd1;
      seq_num         inside {[1:31]};
    }
  }

  // ----------------------------------------------------------
  // Constraints: VALID remote fragment
  // ----------------------------------------------------------
  constraint c_valid_remote {
    if (kind == REMOTE_VALID) {
      traffic_type    == 1'b1;
      reserved_7_1    == 7'd0;
      reserved_23_21  == 3'd0;
      reserved_31_29  == 3'd0;
      payload_len     inside {[1:255]};
      frag_num        inside {[1:31]};
      seq_num         inside {[1:31]};
    }
  }

  // ----------------------------------------------------------
  // Constraint: payload array size matches payload_len
  // ----------------------------------------------------------
  constraint c_payload_size {
    payload.size() == payload_len;
  }

  // ----------------------------------------------------------
  // Constraint: default - keep reserved bits zero
  // ----------------------------------------------------------
  constraint c_reserved_default {
    reserved_7_1    == 7'd0;
    reserved_23_21  == 3'd0;
    reserved_31_29  == 3'd0;
  }

  // ----------------------------------------------------------
  // Constraint: reasonable payload size by default
  // ----------------------------------------------------------
  constraint c_payload_len_default {
    payload_len inside {[1:255]};
  }

  // ----------------------------------------------------------
  // Constructor
  // ----------------------------------------------------------
  function new(trans_kind_e k = LOCAL_VALID);
    kind = k;

    // Spec-valid safe defaults
    traffic_type    = 1'b0;
    reserved_7_1    = 7'd0;
    payload_len     = 8'd4;
    frag_num        = 5'd1;
    reserved_23_21  = 3'd0;
    seq_num         = 5'd1;
    reserved_31_29  = 3'd0;

    if (k == REMOTE_VALID) begin
      traffic_type = 1'b1;
    end

    payload = new[payload_len];
    foreach (payload[i]) payload[i] = i[7:0];
  endfunction

  // ----------------------------------------------------------
  // Assemble cfg word from fields
  // ----------------------------------------------------------
  function logic [31:0] get_cfg();
    logic [31:0] c;
    c[0]     = traffic_type;
    c[7:1]   = reserved_7_1;
    c[15:8]  = payload_len;
    c[20:16] = frag_num;
    c[23:21] = reserved_23_21;
    c[28:24] = seq_num;
    c[31:29] = reserved_31_29;
    return c;
  endfunction

  // ----------------------------------------------------------
  // CRC16-CCITT (poly 0x1021, init 0xFFFF) over payload
  // ----------------------------------------------------------
  function logic [15:0] calc_crc16();
    logic [15:0] crc;
    crc = 16'hFFFF;
    foreach (payload[i]) begin
      crc ^= {payload[i], 8'h00};
      for (int b = 0; b < 8; b++) begin
        if (crc[15]) crc = (crc << 1) ^ 16'h1021;
        else         crc = (crc << 1);
      end
    end
    return crc;
  endfunction

  // ----------------------------------------------------------
  // Set CRC bytes from computed CRC16
  // ----------------------------------------------------------
  function void set_crc();
    logic [15:0] crc;
    crc = calc_crc16();
    crc_bytes[0] = crc[15:8];
    crc_bytes[1] = crc[7:0];
  endfunction

  // ----------------------------------------------------------
  // Print transaction for debug
  // ----------------------------------------------------------
  function void print(string tag = "");
    $display("[TRANS]%s type=%s seq=%0d frag=%0d len=%0d reserved=[%0b|%0b|%0b]",
      tag,
      traffic_type ? "REMOTE" : "LOCAL",
      seq_num, frag_num, payload_len,
      reserved_7_1, reserved_23_21, reserved_31_29);
  endfunction

  // ----------------------------------------------------------
  // Deep copy
  // ----------------------------------------------------------
  function bird_transaction copy();
    bird_transaction t = new(this.kind);
    t.traffic_type    = this.traffic_type;
    t.reserved_7_1    = this.reserved_7_1;
    t.payload_len     = this.payload_len;
    t.frag_num        = this.frag_num;
    t.reserved_23_21  = this.reserved_23_21;
    t.seq_num         = this.seq_num;
    t.reserved_31_29  = this.reserved_31_29;
    t.payload         = new[this.payload.size()](this.payload);
    t.crc_bytes       = this.crc_bytes;
    return t;
  endfunction

endclass : bird_transaction


`endif // BIRD_TRANSACTION_SV


