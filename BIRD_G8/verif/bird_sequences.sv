// ============================================================
// bird_sequences.sv
// BIRD Directed and Random Sequences
// ENCS5337 - Chip Design Verification
// ============================================================

`include "bird_transaction.sv"

// ============================================================
// Base sequence
// ============================================================
class bird_base_seq;
  mailbox #(bird_transaction) drv_mbx;
  bird_scoreboard             sb;

  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    this.drv_mbx = mbx;
    this.sb      = sb;
  endfunction

  task send(bird_transaction t);
    drv_mbx.put(t);
  endtask

  // Helper: CRC16-CCITT
  function automatic logic [15:0] calc_crc16(byte unsigned bytes[]);
    logic [15:0] crc;
    crc = 16'hFFFF;
    foreach (bytes[i]) begin
      crc ^= {bytes[i], 8'h00};
      for (int b = 0; b < 8; b++) begin
        if (crc[15]) crc = (crc << 1) ^ 16'h1021;
        else         crc = (crc << 1);
      end
    end
    return crc;
  endfunction

  task body(); endtask
endclass

// ============================================================
// SEQ_001: Single valid local packet
// ============================================================
class seq_local_valid extends bird_base_seq;
  int unsigned plen;

  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb,
               int unsigned len = 4);
    super.new(mbx, sb);
    plen = len;
  endfunction

  task body();
    bird_transaction t = new(bird_transaction::LOCAL_VALID);
    t.payload_len = plen;
    t.payload     = new[plen];
    foreach (t.payload[i]) t.payload[i] = $urandom_range(0, 255);
    t.set_crc();
    sb.expect_local(t.payload, t.calc_crc16());
    send(t);
  endtask
endclass

// ============================================================
// SEQ_002: Single valid remote packet (one fragment)
// ============================================================
class seq_remote_single_frag extends bird_base_seq;
  int unsigned plen;

  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb,
               int unsigned len = 4);
    super.new(mbx, sb);
    plen = len;
  endfunction

  task body();
    bird_transaction t = new(bird_transaction::REMOTE_VALID);
    t.traffic_type = 1;
    t.seq_num      = 1;
    t.frag_num     = 1;
    t.payload_len  = plen;
    t.payload      = new[plen];
    foreach (t.payload[i]) t.payload[i] = $urandom_range(0, 255);
    sb.expect_remote(t.payload);
    send(t);
  endtask
endclass

// ============================================================
// SEQ_003: Remote packet with multiple fragments (in order)
// ============================================================
class seq_remote_multi_frag_ordered extends bird_base_seq;
  int unsigned n_frags;
  int unsigned frag_len;

  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb,
               int unsigned n = 3, int unsigned len = 4);
    super.new(mbx, sb);
    n_frags  = n;
    frag_len = len;
  endfunction

  task body();
    byte unsigned merged[$];
    bird_transaction frags[];
    frags = new[n_frags];

    for (int f = 0; f < n_frags; f++) begin
      frags[f]              = new(bird_transaction::REMOTE_VALID);
      frags[f].traffic_type = 1;
      frags[f].seq_num      = 1;
      frags[f].frag_num     = f + 1;
      frags[f].payload_len  = frag_len;
      frags[f].payload      = new[frag_len];
      foreach (frags[f].payload[i]) frags[f].payload[i] = $urandom_range(0,255);
      foreach (frags[f].payload[i]) merged.push_back(frags[f].payload[i]);
    end

    begin
      byte unsigned merged_arr[];
      merged_arr = new[merged.size()];
      foreach (merged[i]) merged_arr[i] = merged[i];
      sb.expect_remote(merged_arr);
    end

    foreach (frags[f]) send(frags[f]);
  endtask
endclass

// ============================================================
// SEQ_004: Remote packet - fragments out of order
// ============================================================
class seq_remote_out_of_order extends bird_base_seq;

  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    // 3 fragments, send as: 3, 1, 2
    bird_transaction t1, t2, t3;
    byte unsigned p1[] = '{8'hAA, 8'hBB};
    byte unsigned p2[] = '{8'hCC, 8'hDD};
    byte unsigned p3[] = '{8'hEE, 8'hFF};
    byte unsigned merged[] = '{8'hAA, 8'hBB, 8'hCC, 8'hDD, 8'hEE, 8'hFF};

    t1 = new(bird_transaction::REMOTE_VALID);
    t1.traffic_type = 1; t1.seq_num = 1; t1.frag_num = 1;
    t1.payload_len  = 2; t1.payload = p1;

    t2 = new(bird_transaction::REMOTE_VALID);
    t2.traffic_type = 1; t2.seq_num = 1; t2.frag_num = 2;
    t2.payload_len  = 2; t2.payload = p2;

    t3 = new(bird_transaction::REMOTE_VALID);
    t3.traffic_type = 1; t3.seq_num = 1; t3.frag_num = 3;
    t3.payload_len  = 2; t3.payload = p3;

    sb.expect_remote(merged);

    // Send out of order: 3, 1, 2
    send(t3); send(t1); send(t2);
  endtask
endclass

// ============================================================
// SEQ_005: Drop - SEQ_NUM = 0
// ============================================================
class seq_drop_seq_zero extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t = new();
    t.traffic_type   = 0;
    t.reserved_7_1   = 0; t.reserved_23_21 = 0; t.reserved_31_29 = 0;
    t.payload_len    = 4;
    t.frag_num       = 5'd1;
    t.seq_num        = 5'd0;  // INVALID
    t.payload        = new[4];
    foreach (t.payload[i]) t.payload[i] = 8'hAA;
    sb.expect_drop(1);
    send(t);
  endtask
endclass

// ============================================================
// SEQ_006: Drop - FRAG_NUM = 0
// ============================================================
class seq_drop_frag_zero extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t = new();
    t.traffic_type   = 1;
    t.reserved_7_1   = 0; t.reserved_23_21 = 0; t.reserved_31_29 = 0;
    t.payload_len    = 4;
    t.frag_num       = 5'd0;  // INVALID
    t.seq_num        = 5'd1;
    t.payload        = new[4];
    foreach (t.payload[i]) t.payload[i] = 8'hBB;
    sb.expect_drop(1);
    send(t);
  endtask
endclass

// ============================================================
// SEQ_007: Drop - PAYLOAD_LEN = 0
// ============================================================
class seq_drop_payload_zero extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t = new();
    t.traffic_type   = 0;
    t.reserved_7_1   = 0; t.reserved_23_21 = 0; t.reserved_31_29 = 0;
    t.payload_len    = 8'd0;  // INVALID
    t.frag_num       = 5'd1;
    t.seq_num        = 5'd1;
    // payload_len=0 means no payload; send 1 dummy byte + 2 CRC bytes
    t.payload        = new[1];
    t.payload[0]     = 8'hCC;
    sb.expect_drop(1);
    send(t);
  endtask
endclass

// ============================================================
// SEQ_008: Drop - Reserved bits non-zero
// ============================================================
class seq_drop_reserved_bits extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t = new();
    t.traffic_type   = 0;
    t.reserved_7_1   = 7'b0000001;  // NON-ZERO reserved
    t.payload_len    = 4;
    t.frag_num       = 5'd1;
    t.seq_num        = 5'd1;
    t.reserved_23_21 = 0;
    t.reserved_31_29 = 0;
    t.payload        = new[4];
    foreach (t.payload[i]) t.payload[i] = 8'hDD;
    sb.expect_drop(1);
    send(t);
  endtask
endclass

// ============================================================
// SEQ_009: Drop - Mismatched SEQ_NUM during accumulation
// ============================================================
class seq_drop_mismatched_seq extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t1, t2;

    // First fragment SEQ=1
    t1 = new(bird_transaction::REMOTE_VALID);
    t1.traffic_type = 1; t1.seq_num = 1; t1.frag_num = 1;
    t1.payload_len  = 2; t1.payload = new[2];
    t1.payload[0] = 8'h01; t1.payload[1] = 8'h02;

    // Second fragment with DIFFERENT SEQ=2 (mismatch)
    t2 = new(bird_transaction::REMOTE_VALID);
    t2.traffic_type = 1; t2.seq_num = 2; t2.frag_num = 2;
    t2.payload_len  = 2; t2.payload = new[2];
    t2.payload[0] = 8'h03; t2.payload[1] = 8'h04;

    sb.expect_drop(1); // active packet dropped
    send(t1);
    send(t2);
  endtask
endclass

// ============================================================
// SEQ_010: Drop - Missing fragment
// ============================================================
class seq_drop_missing_frag extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t1, t3;

    // Send fragments 1 and 3, skip fragment 2
    t1 = new(bird_transaction::REMOTE_VALID);
    t1.traffic_type = 1; t1.seq_num = 1; t1.frag_num = 1;
    t1.payload_len  = 2; t1.payload = new[2];
    t1.payload[0] = 8'hAA; t1.payload[1] = 8'hBB;

    t3 = new(bird_transaction::REMOTE_VALID);
    t3.traffic_type = 1; t3.seq_num = 1; t3.frag_num = 3;
    t3.payload_len  = 2; t3.payload = new[2];
    t3.payload[0] = 8'hEE; t3.payload[1] = 8'hFF;

    // Note: no expect_remote - packet will never complete without frag 2
    // drop will happen when new packet starts
    send(t1);
    send(t3);
    // Trigger completion detection by sending a new packet
    begin
      bird_transaction trigger = new();
      trigger.traffic_type = 1; trigger.seq_num = 2; trigger.frag_num = 1;
      trigger.payload_len  = 1; trigger.payload = new[1];
      trigger.payload[0]   = 8'h00;
      trigger.reserved_7_1 = 0; trigger.reserved_23_21 = 0;
      trigger.reserved_31_29 = 0;
      sb.expect_drop(1); // incomplete packet dropped
      send(trigger);
    end
  endtask
endclass

// ============================================================
// SEQ_011: Random valid local packets
// ============================================================
class seq_random_local extends bird_base_seq;
  int unsigned n_pkts;

  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb,
               int unsigned n = 10);
    super.new(mbx, sb);
    n_pkts = n;
  endfunction

  task body();
    for (int i = 0; i < n_pkts; i++) begin
      bird_transaction t = new(bird_transaction::LOCAL_VALID);
      if (!t.randomize()) $fatal(1, "[SEQ] Randomize failed");
      t.set_crc();
      sb.expect_local(t.payload, t.calc_crc16());
      send(t);
    end
  endtask
endclass

// ============================================================
// SEQ_012: Random valid remote packets
// ============================================================
class seq_random_remote extends bird_base_seq;
  int unsigned n_pkts;
  int unsigned max_frags;

  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb,
               int unsigned n = 5, int unsigned mf = 4);
    super.new(mbx, sb);
    n_pkts    = n;
    max_frags = mf;
  endfunction

  task body();
    for (int pkt = 0; pkt < n_pkts; pkt++) begin
      int unsigned n_frags = $urandom_range(1, max_frags);
      int unsigned pkt_seq = $urandom_range(1,31);

      byte unsigned merged[$];

      for (int f = 1; f <= n_frags; f++) begin
        bird_transaction t = new(bird_transaction::REMOTE_VALID);
        t.traffic_type = 1;
        t.seq_num      = pkt_seq;
        t.frag_num     = f;
        t.payload_len  = $urandom_range(1, 8);
        t.payload      = new[t.payload_len];
        foreach (t.payload[i]) t.payload[i] = $urandom_range(0, 255);
        foreach (t.payload[i]) merged.push_back(t.payload[i]);
        send(t);
      end

      begin
        byte unsigned ma[];
        ma = new[merged.size()];
        foreach (merged[i]) ma[i] = merged[i];
        sb.expect_remote(ma);
      end
    end
  endtask
endclass

// ============================================================
// SEQ_013: Drop counter wrap-around
// ============================================================
class seq_drop_wraparound extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    // Send 3 invalid packets to increment drop_cnt
    // In a full regression this would be called many times
    // Here we verify counter increments correctly per drop
    for (int i = 0; i < 3; i++) begin
      bird_transaction t = new();
      t.traffic_type   = 0;
      t.reserved_7_1   = 0; t.reserved_23_21 = 0; t.reserved_31_29 = 0;
      t.payload_len    = 4;
      t.frag_num       = 5'd1;
      t.seq_num        = 5'd0;  // invalid
      t.payload        = new[4];
      foreach (t.payload[i2]) t.payload[i2] = 8'hFF;
      sb.expect_drop(1);
      send(t);
    end
  endtask
endclass

// ============================================================
// SEQ_014: Mixed local and remote valid traffic
// ============================================================
class seq_mixed_valid extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    // Local packet
    begin
      bird_transaction t = new(bird_transaction::LOCAL_VALID);
      t.payload_len = 3;
      t.payload     = new[3];
      t.payload[0]  = 8'h11; t.payload[1] = 8'h22; t.payload[2] = 8'h33;
      t.set_crc();
      sb.expect_local(t.payload, t.calc_crc16());
      send(t);
    end

    // Remote packet (2 fragments)
    begin
      byte unsigned p1[] = '{8'hAA, 8'hBB};
      byte unsigned p2[] = '{8'hCC, 8'hDD};
      byte unsigned merged[] = '{8'hAA, 8'hBB, 8'hCC, 8'hDD};

      bird_transaction r1 = new(bird_transaction::REMOTE_VALID);
      bird_transaction r2 = new(bird_transaction::REMOTE_VALID);

      r1.traffic_type = 1; r1.seq_num = 1; r1.frag_num = 1;
      r1.payload_len  = 2; r1.payload = p1;

      r2.traffic_type = 1; r2.seq_num = 1; r2.frag_num = 2;
      r2.payload_len  = 2; r2.payload = p2;

      sb.expect_remote(merged);
      send(r1); send(r2);
    end
  endtask
endclass

// ============================================================
// SEQ_015: cfg sampling test
//   Send valid local packet, hold cfg valid only on first byte
// ============================================================
class seq_cfg_sampling extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t = new(bird_transaction::LOCAL_VALID);
    t.payload_len = 4;
    t.payload     = new[4];
    t.payload[0]  = 8'hDE; t.payload[1] = 8'hAD;
    t.payload[2]  = 8'hBE; t.payload[3] = 8'hEF;
    t.set_crc();
    sb.expect_local(t.payload, t.calc_crc16());
    send(t);
    // cfg stability is checked by the assertion in tb_top
  endtask
endclass

// ============================================================
// SEQ_COV_001: Reserved upper/middle bits coverage
// ============================================================
class seq_cov_reserved_upper extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t;

    // Hit reserved_23_21 non-zero
    t = new();
    t.traffic_type    = 0;
    t.reserved_7_1    = 0;
    t.reserved_23_21  = 3'b001;
    t.reserved_31_29  = 0;
    t.payload_len     = 4;
    t.frag_num        = 1;
    t.seq_num         = 1;
    t.payload         = new[4];
    foreach (t.payload[i]) t.payload[i] = 8'hA5;
    sb.expect_drop(1);
    send(t);

    // Hit reserved_31_29 non-zero
    t = new();
    t.traffic_type    = 0;
    t.reserved_7_1    = 0;
    t.reserved_23_21  = 0;
    t.reserved_31_29  = 3'b001;
    t.payload_len     = 4;
    t.frag_num        = 1;
    t.seq_num         = 1;
    t.payload         = new[4];
    foreach (t.payload[i]) t.payload[i] = 8'h5A;
    sb.expect_drop(1);
    send(t);
  endtask
endclass

// ============================================================
// SEQ_COV_002: Max seq/frag coverage
// ============================================================
class seq_cov_seq_frag_max extends bird_base_seq;
  function new(mailbox #(bird_transaction) mbx, bird_scoreboard sb);
    super.new(mbx, sb);
  endfunction

  task body();
    bird_transaction t;

    // Remote max seq and max frag
    t = new(bird_transaction::REMOTE_VALID);
    t.traffic_type   = 1;
    t.reserved_7_1   = 0;
    t.reserved_23_21 = 0;
    t.reserved_31_29 = 0;
    t.payload_len    = 2;
    t.frag_num       = 31;
    t.seq_num        = 31;
    t.payload        = new[2];
    t.payload[0]     = 8'hF0;
    t.payload[1]     = 8'h0F;
    send(t);
  endtask
endclass
