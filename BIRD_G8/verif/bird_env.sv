// bird_env.sv
// BIRD Verification Environment

`include "bird_agent.sv"
`include "bird_scoreboard.sv"
`include "bird_coverage.sv"

class bird_env;

  // Components
  bird_agent      agent;
  bird_scoreboard scoreboard;
  bird_coverage   coverage;

  // Constructor
  function new(virtual bird_if.driver_mp  drv_vif,
               virtual bird_if.monitor_mp mon_vif);

    agent      = new(drv_vif, mon_vif);
    scoreboard = new(agent.local_mbx, agent.remote_mbx, agent.drop_mbx);
    coverage   = new(mon_vif);

  endfunction

  // Run environment
  task run();
    fork
      agent.run();
      scoreboard.run();
      coverage.run();
    join_none
  endtask

  // Apply reset
  task apply_reset(int cycles = 5);
    agent.apply_reset(cycles);
  endtask

  // Send transaction via agent mailbox
  task send(bird_transaction trans);
    agent.drv_mbx.put(trans);
  endtask

  // End-of-test wrap-up
  task wrap_up();
    // Wait a few cycles for outputs to settle
    repeat(20) @(agent.driver.vif.driver_cb);

    // Scoreboard final checks
    scoreboard.check_drop_cnt();
    scoreboard.check_no_pending_expected();
    scoreboard.report();

    // Coverage report
    coverage.report();
  endtask

endclass : bird_env
