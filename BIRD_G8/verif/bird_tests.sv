// bird_tests.sv
// BIRD Test Cases 

`ifndef BIRD_TESTS_SV
`define BIRD_TESTS_SV

`include "bird_env.sv"
`include "bird_sequences.sv"

`include "tests/bird_reset_handshake_tests.sv"
`include "tests/bird_local_tests.sv"
`include "tests/bird_remote_tests.sv"
`include "tests/bird_drop_random_coverage_tests.sv"

`endif 