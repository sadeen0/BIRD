// bird_monitor.sv
// BIRD Monitor
// ENCS5337 - Chip Design Verification

// Observed output packet structures
class bird_local_pkt;
  byte unsigned data[];    // payload + 2 CRC bytes
  time          timestamp;

  function new();
    timestamp = $time;
  endfunction

  function void print(string tag = "");
    $write("[MON-LOCAL]%s bytes[%0d]= ", tag, data.size());
    foreach (data[i]) $write("%02h ", data[i]);
    $display(" @%0t", timestamp);
  endfunction
endclass

class bird_remote_pkt;
  logic [31:0] words[];    // packed 32-bit words (payload) + CRC word
  time         timestamp;

  function new();
    timestamp = $time;
  endfunction

  function void print(string tag = "");
    $write("[MON-REMOTE]%s words[%0d]= ", tag, words.size());
    foreach (words[i]) $write("%08h ", words[i]);
    $display(" @%0t", timestamp);
  endfunction
endclass

// Monitor class
class bird_monitor;

  // Virtual interface
  virtual bird_if.monitor_mp vif;

  // Mailboxes to scoreboard
  mailbox #(bird_local_pkt)  local_mbx;
  mailbox #(bird_remote_pkt) remote_mbx;

  // drop_cnt tracking
  logic [15:0] prev_drop_cnt;

  // Mailbox for drop_cnt changes
  mailbox #(int) drop_mbx;

  // Constructor
  function new(virtual bird_if.monitor_mp vif,
               mailbox #(bird_local_pkt)  lmbx,
               mailbox #(bird_remote_pkt) rmbx,
               mailbox #(int)             dmbx);
    this.vif        = vif;
    this.local_mbx  = lmbx;
    this.remote_mbx = rmbx;
    this.drop_mbx   = dmbx;
    prev_drop_cnt   = 16'd0;
  endfunction

  // Main run - fork all monitoring tasks
  task run();
    fork
      monitor_local_output();
      monitor_remote_output();
      monitor_drop_cnt();
    join_none
  endtask

  // Monitor local output stream (8-bit)
  // Collect bytes while local_vld=1, local_rdy=1
  task monitor_local_output();
    byte unsigned collected[$];
    bird_local_pkt pkt;

    forever begin
      @(vif.monitor_cb);
      if (!vif.monitor_cb.rst_n) begin
        collected.delete();
        continue;
      end

      // Sample on handshake
      if (vif.monitor_cb.local_vld && vif.monitor_cb.local_rdy) begin
        collected.push_back(vif.monitor_cb.data_local);
        $display("[MON-LOCAL] Sampled byte 0x%02h at %0t",
                  vif.monitor_cb.data_local, $time);
      end

      // Detect end of local packet: valid goes low after bytes
      if (collected.size() > 0 && !vif.monitor_cb.local_vld) begin
        pkt = new();
        pkt.data = new[collected.size()];
        foreach (collected[i]) pkt.data[i] = collected[i];
        pkt.print("[captured]");
        local_mbx.put(pkt);
        collected.delete();
      end
    end
  endtask

  // Monitor remote output stream (32-bit)
  task monitor_remote_output();
    logic [31:0] collected[$];
    bird_remote_pkt pkt;

    forever begin
      @(vif.monitor_cb);
      if (!vif.monitor_cb.rst_n) begin
        collected.delete();
        continue;
      end

      // Sample on handshake
      if (vif.monitor_cb.remote_vld && vif.monitor_cb.remote_rdy) begin
        collected.push_back(vif.monitor_cb.data_remote);
        $display("[MON-REMOTE] Sampled word 0x%08h at %0t",
                  vif.monitor_cb.data_remote, $time);
      end

      // Detect end of remote packet: valid goes low
      if (collected.size() > 0 && !vif.monitor_cb.remote_vld) begin
        pkt = new();
        pkt.words = new[collected.size()];
        foreach (collected[i]) pkt.words[i] = collected[i];
        pkt.print("[captured]");
        remote_mbx.put(pkt);
        collected.delete();
      end
    end
  endtask

  // Monitor drop_cnt changes
  task monitor_drop_cnt();
    forever begin
      @(vif.monitor_cb);
      if (!vif.monitor_cb.rst_n) begin
        prev_drop_cnt = 16'd0;
        continue;
      end

      if (vif.monitor_cb.drop_cnt != prev_drop_cnt) begin
        int delta;
        // Handle wrap-around
        delta = int'(vif.monitor_cb.drop_cnt) - int'(prev_drop_cnt);
        if (delta < 0) delta += 65536;
        $display("[MON-DROP] drop_cnt changed: %0d -> %0d (delta=%0d) @%0t",
                  prev_drop_cnt, vif.monitor_cb.drop_cnt, delta, $time);
        drop_mbx.put(delta);
        prev_drop_cnt = vif.monitor_cb.drop_cnt;
      end
    end
  endtask

  // Check no output produced (for silent drop verification)
  function bit no_output_pending();
    return (local_mbx.num() == 0 && remote_mbx.num() == 0);
  endfunction

endclass : bird_monitor
