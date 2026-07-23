// bird_driver.sv

`include "bird_transaction.sv"

class bird_driver;
  virtual bird_if.driver_mp vif;
  mailbox #(bird_transaction) drv_mbx;

  function new(virtual bird_if.driver_mp vif, mailbox #(bird_transaction) mbx);
    this.vif     = vif;
    this.drv_mbx = mbx;
  endfunction

  task run();
    bird_transaction trans;

    // Initialize outputs
    vif.driver_cb.in_vld     <= 1'b0;
    vif.driver_cb.data_in    <= 8'h00;
    vif.driver_cb.cfg        <= 32'h0;
    vif.driver_cb.local_rdy  <= 1'b1;
    vif.driver_cb.remote_rdy <= 1'b1;

    forever begin
      drv_mbx.get(trans);
      drive_fragment(trans);
    end
  endtask

  task drive_fragment(bird_transaction trans);
    logic [31:0] cfg_word;
    logic [15:0] crc_val;

    // Compute CRC and build cfg
    trans.set_crc();
    cfg_word = trans.get_cfg();
    crc_val  = trans.calc_crc16();

    // Drive first payload byte with cfg valid (cfg sampled on first byte)
    @(vif.driver_cb);
    vif.driver_cb.cfg     <= cfg_word;
    vif.driver_cb.in_vld  <= 1'b1;
    vif.driver_cb.data_in <= trans.payload[0];

    @(vif.driver_cb);
    while (!vif.driver_cb.in_rdy) begin
      @(vif.driver_cb);
    end

    for (int i = 1; i < trans.payload_len; i++) begin
      @(vif.driver_cb);
      vif.driver_cb.in_vld  <= 1'b1;
      vif.driver_cb.data_in <= trans.payload[i];
      // Wait for ready
      @(vif.driver_cb);
      while (!vif.driver_cb.in_rdy) begin
        @(vif.driver_cb);
      end
    end
        // Drive CRC high byte
    @(vif.driver_cb);
    vif.driver_cb.in_vld  <= 1'b1;
    vif.driver_cb.data_in <= crc_val[15:8];
    @(vif.driver_cb);
    while (!vif.driver_cb.in_rdy) begin
      @(vif.driver_cb);
    end

    // Drive CRC low byte
    @(vif.driver_cb);
    vif.driver_cb.in_vld  <= 1'b1;
    vif.driver_cb.data_in <= crc_val[7:0];
    @(vif.driver_cb);
    while (!vif.driver_cb.in_rdy) begin
      @(vif.driver_cb);
    end

    // Deassert valid after fragment is done
    @(vif.driver_cb);
    vif.driver_cb.in_vld <= 1'b0;
    vif.driver_cb.cfg    <= 32'h0;

  endtask

  task apply_reset(int cycles = 5);
    vif.driver_cb.rst_n  <= 1'b0;
    vif.driver_cb.in_vld <= 1'b0;
    repeat (cycles) @(vif.driver_cb);
    vif.driver_cb.rst_n  <= 1'b1;
    @(vif.driver_cb);
    $display("[DRIVER] Reset released at time %0t", $time);
  endtask

  // Assert reset mid-transfer
  task assert_reset();
    vif.driver_cb.rst_n <= 1'b0;
    @(vif.driver_cb);
    $display("[DRIVER] Reset asserted mid-transfer at time %0t", $time);
  endtask

  task deassert_reset();
    vif.driver_cb.rst_n <= 1'b1;
    @(vif.driver_cb);
    $display("[DRIVER] Reset deasserted at time %0t", $time);
  endtask

  task set_local_rdy(logic val);
    vif.driver_cb.local_rdy <= val;
  endtask

  task set_remote_rdy(logic val);
    vif.driver_cb.remote_rdy <= val;
  endtask

endclass : bird_driver