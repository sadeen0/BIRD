// ============================================================
// bird_agent.sv
// BIRD Agent (wraps Driver + Monitor)
// ENCS5337 - Chip Design Verification
// ============================================================

`include "bird_driver.sv"
`include "bird_monitor.sv"

class bird_agent;

  // ----------------------------------------------------------
  // Components
  // ----------------------------------------------------------
  bird_driver  driver;
  bird_monitor monitor;

  // ----------------------------------------------------------
  // Mailboxes
  // ----------------------------------------------------------
  mailbox #(bird_transaction) drv_mbx;     // seq -> driver
  mailbox #(bird_local_pkt)   local_mbx;   // monitor -> scoreboard
  mailbox #(bird_remote_pkt)  remote_mbx;  // monitor -> scoreboard
  mailbox #(int)              drop_mbx;    // monitor -> scoreboard

  // ----------------------------------------------------------
  // Constructor
  // ----------------------------------------------------------
  function new(virtual bird_if.driver_mp  drv_vif,
               virtual bird_if.monitor_mp mon_vif);

    // Create mailboxes
    drv_mbx    = new();
    local_mbx  = new();
    remote_mbx = new();
    drop_mbx   = new();

    // Create driver and monitor
    driver  = new(drv_vif, drv_mbx);
    monitor = new(mon_vif, local_mbx, remote_mbx, drop_mbx);

  endfunction

  // ----------------------------------------------------------
  // Run agent (fork driver and monitor)
  // ----------------------------------------------------------
  task run();
    fork
      driver.run();
      monitor.run();
    join_none
  endtask

  // ----------------------------------------------------------
  // Convenience: apply reset through driver
  // ----------------------------------------------------------
  task apply_reset(int cycles = 5);
    driver.apply_reset(cycles);
  endtask

endclass : bird_agent
