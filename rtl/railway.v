`timescale 1ns / 1ps

module railway_signal_system #(
    parameter [3:0] CLEARANCE_DELAY = 4'd4
)(
    input clk,
    input rst_n,

    input train_detected_main,
    input train_detected_loop,
    input station_occupied,
    input express_train,

    output reg [1:0] signal_main,
    output reg [1:0] signal_loop
);

// Signal encoding
localparam RED    = 2'b00;
localparam YELLOW = 2'b01;
localparam GREEN  = 2'b10;

// FSM state encoding
localparam IDLE             = 3'd0;
localparam MAIN_APPROACH    = 3'd1;
localparam LOOP_APPROACH    = 3'd2;
localparam MAIN_CLEAR       = 3'd3;
localparam LOOP_CLEAR       = 3'd4;
localparam EXPRESS_APPROACH = 3'd5;
localparam EXPRESS_CLEAR    = 3'd6;
localparam BLOCKED          = 3'd7;

(* fsm_encoding = "auto" *) reg [2:0] current_state;
reg [2:0] next_state;

// Clearance delay counter
reg [3:0] clearance_counter;


// ========================================
// 1. State Register
// ========================================

always @(posedge clk) begin
    if (!rst_n)
        current_state <= BLOCKED;
    else
        current_state <= next_state;
end


// ========================================
// 2. Clearance Counter
// ========================================

always @(posedge clk) begin
    if (!rst_n) begin
        clearance_counter <= 4'd0;
    end
    else if (current_state != next_state) begin
        clearance_counter <= 4'd0;
    end
    else if (
        current_state == MAIN_APPROACH ||
        current_state == LOOP_APPROACH ||
        current_state == EXPRESS_APPROACH
    ) begin
        // Saturating counter
        if (clearance_counter < CLEARANCE_DELAY)
            clearance_counter <= clearance_counter + 1'b1;
    end
    else begin
        clearance_counter <= 4'd0;
    end
end


// ========================================
// 3. Next-State Logic
// ========================================

always @(*) begin

    next_state = current_state;

    case (current_state)

        IDLE: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (train_detected_main && express_train)
                next_state = EXPRESS_APPROACH;

            else if (train_detected_main)
                next_state = MAIN_APPROACH;

            else if (train_detected_loop)
                next_state = LOOP_APPROACH;

            else
                next_state = IDLE;
        end


        MAIN_APPROACH: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (!train_detected_main)
                next_state = BLOCKED;

            else if (express_train)
                next_state = EXPRESS_APPROACH;

            else if (clearance_counter >= CLEARANCE_DELAY)
                next_state = MAIN_CLEAR;
        end


        LOOP_APPROACH: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (!train_detected_loop)
                next_state = BLOCKED;

            else if (train_detected_main && express_train)
                next_state = EXPRESS_APPROACH;

            else if (clearance_counter >= CLEARANCE_DELAY)
                next_state = LOOP_CLEAR;
        end


        EXPRESS_APPROACH: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (!train_detected_main)
                next_state = BLOCKED;

            else if (clearance_counter >= CLEARANCE_DELAY)
                next_state = EXPRESS_CLEAR;
        end


        MAIN_CLEAR: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (!train_detected_main)
                next_state = BLOCKED;

            else
                next_state = MAIN_CLEAR;
        end


        LOOP_CLEAR: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (!train_detected_loop)
                next_state = BLOCKED;

            else
                next_state = LOOP_CLEAR;
        end


        EXPRESS_CLEAR: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (!train_detected_main)
                next_state = BLOCKED;

            else
                next_state = EXPRESS_CLEAR;
        end


        BLOCKED: begin
            if (station_occupied)
                next_state = BLOCKED;

            else if (train_detected_main && express_train)
                next_state = EXPRESS_APPROACH;

            else if (train_detected_main)
                next_state = MAIN_APPROACH;

            else if (train_detected_loop)
                next_state = LOOP_APPROACH;

            else
                next_state = IDLE;
        end


        default: begin
            next_state = BLOCKED;
        end

    endcase
end


// ========================================
// 4. Moore FSM Output Logic
// ========================================

always @(*) begin

    // Default: both signals RED
    signal_main = RED;
    signal_loop = RED;

    case (current_state)

        IDLE: begin
            signal_main = GREEN;
            signal_loop = GREEN;
        end

        MAIN_APPROACH: begin
            signal_main = YELLOW;
            signal_loop = RED;
        end

        LOOP_APPROACH: begin
            signal_main = RED;
            signal_loop = YELLOW;
        end

        MAIN_CLEAR: begin
            signal_main = GREEN;
            signal_loop = RED;
        end

        LOOP_CLEAR: begin
            signal_main = RED;
            signal_loop = GREEN;
        end

        EXPRESS_APPROACH: begin
            signal_main = YELLOW;
            signal_loop = RED;
        end

        EXPRESS_CLEAR: begin
            signal_main = GREEN;
            signal_loop = RED;
        end

        BLOCKED: begin
            signal_main = RED;
            signal_loop = RED;
        end

        default: begin
            signal_main = RED;
            signal_loop = RED;
        end

    endcase
end

endmodule
