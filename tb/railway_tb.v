`timescale 1ns / 1ps

module railway_signal_tb;

// Inputs
reg clk;
reg rst_n;
reg train_detected_main;
reg train_detected_loop;
reg station_occupied;
reg express_train;

// Outputs
wire [1:0] signal_main;
wire [1:0] signal_loop;

// Signal encoding
localparam RED    = 2'b00;
localparam YELLOW = 2'b01;
localparam GREEN  = 2'b10;

integer tests_passed;


// DUT instantiation
railway_signal_system #(
    .CLEARANCE_DELAY(4'd4)
) uut (
    .clk(clk),
    .rst_n(rst_n),
    .train_detected_main(train_detected_main),
    .train_detected_loop(train_detected_loop),
    .station_occupied(station_occupied),
    .express_train(express_train),
    .signal_main(signal_main),
    .signal_loop(signal_loop)
);


// Clock generation
initial clk = 0;

always #5 clk = ~clk;


// Waveform generation
initial begin
    $dumpfile("railway.vcd");
    $dumpvars(0, railway_signal_tb);
end


// ========================================
// Task: Wait for clock cycles
// ========================================

task wait_cycles;
    input integer cycles;

    begin
        repeat (cycles) @(posedge clk);
        #1;
    end
endtask


// ========================================
// Task: Check signal outputs
// ========================================

task check_signals;

    input [1:0] expected_main;
    input [1:0] expected_loop;
    input [255:0] test_name;

    begin

        if (
            signal_main !== expected_main ||
            signal_loop !== expected_loop
        ) begin

            $display("FAIL: %0s", test_name);

            $display(
                "Expected: Main=%b Loop=%b",
                expected_main,
                expected_loop
            );

            $display(
                "Actual: Main=%b Loop=%b",
                signal_main,
                signal_loop
            );

            $fatal(1, "Test failed");

        end
        else begin

            tests_passed = tests_passed + 1;

            $display(
                "PASS: %0s | Main=%b Loop=%b",
                test_name,
                signal_main,
                signal_loop
            );

        end
    end

endtask


// ========================================
// Test sequence
// ========================================

initial begin

    tests_passed = 0;

    rst_n = 0;
    train_detected_main = 0;
    train_detected_loop = 0;
    station_occupied = 0;
    express_train = 0;


    // Test 1: Reset
    wait_cycles(2);

    check_signals(
        RED, RED,
        "Reset condition"
    );


    // Test 2: Idle state
    rst_n = 1;

    wait_cycles(1);

    check_signals(
        GREEN, GREEN,
        "Idle state"
    );


    // Test 3: Regular train on main track
    train_detected_main = 1;

    wait_cycles(1);

    check_signals(
        YELLOW, RED,
        "Main train approaching"
    );


    // Test 4: Verify clearance delay
    wait_cycles(4);

    check_signals(
        YELLOW, RED,
        "Main clearance delay"
    );

    wait_cycles(1);

    check_signals(
        GREEN, RED,
        "Main route granted"
    );


    // Test 5: Main train departs
    train_detected_main = 0;

    wait_cycles(1);

    check_signals(
        RED, RED,
        "Main route released"
    );

    wait_cycles(1);

    check_signals(
        GREEN, GREEN,
        "Return to idle"
    );


    // Test 6: Regular train on loop track
    train_detected_loop = 1;

    wait_cycles(1);

    check_signals(
        RED, YELLOW,
        "Loop train approaching"
    );

    wait_cycles(5);

    check_signals(
        RED, GREEN,
        "Loop route granted"
    );


    // Test 7: Express cannot preempt granted route
    train_detected_main = 1;
    express_train = 1;

    wait_cycles(2);

    check_signals(
        RED, GREEN,
        "Granted loop route retained"
    );


    // Test 8: Loop train departs
    train_detected_loop = 0;

    wait_cycles(1);

    check_signals(
        RED, RED,
        "Loop route released"
    );

    wait_cycles(1);

    check_signals(
        YELLOW, RED,
        "Express train approaching"
    );

    wait_cycles(5);

    check_signals(
        GREEN, RED,
        "Express route granted"
    );


    // Test 9: Station becomes occupied
    station_occupied = 1;

    wait_cycles(1);

    check_signals(
        RED, RED,
        "Station occupied"
    );


    // Test 10: Express cannot override occupancy
    wait_cycles(20);

    check_signals(
        RED, RED,
        "Express occupancy restriction"
    );


    // Test 11: Station becomes free
    station_occupied = 0;

    wait_cycles(1);

    check_signals(
        YELLOW, RED,
        "Express awaiting clearance"
    );

    wait_cycles(5);

    check_signals(
        GREEN, RED,
        "Express clearance restored"
    );


    // Test 12: Reset during operation
    rst_n = 0;

    wait_cycles(1);

    check_signals(
        RED, RED,
        "Reset during operation"
    );


    // Test 13: Simultaneous requests
    train_detected_main = 1;
    train_detected_loop = 1;
    express_train = 1;
    station_occupied = 0;
    rst_n = 1;

    wait_cycles(1);

    check_signals(
        YELLOW, RED,
        "Simultaneous train requests"
    );

    wait_cycles(5);

    check_signals(
        GREEN, RED,
        "Express priority granted"
    );


    // Test 14: Long duration operation
    wait_cycles(20);

    check_signals(
        GREEN, RED,
        "Long duration stability"
    );


    // Simulation summary
    $display("--------------------------------");
    $display("ALL TESTS PASSED");
    $display("Total checks passed: %0d", tests_passed);
    $display("--------------------------------");

    $finish;

end

endmodule
