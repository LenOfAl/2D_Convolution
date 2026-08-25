`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/13/2026 01:43:03 PM
// Design Name: 
// Module Name: conv
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module conv #(parameter M=960, N=3)(
    input clk,
    input clk_2,
    input rst,
    input [7:0] A,
    output reg signed [19:0] mac,
    output reg done,
    output reg ready,
    output reg out_ready
    );
    
    localparam INIT = 4'd0,  // Initialize registers and setup
               LOAD_A1 = 4'd1,  // Load M elements into BRAM A1
               LOAD_A2 = 4'd2,  // Load M elements into BRAM A2
               LOAD_A3 = 4'd3,  // Load M elements into BRAM A3
               PREP_MAC = 4'd4,  // Reset addresses to begin MAC operations
               SET_ADDR = 4'd5,  // Set memory read addresses for window
               WAIT_MEM = 4'd6,  // 1-cycle wait state for BRAM read latency
               MAC_OP = 4'd7,  // Multiply and Accumulate operation
               MAC_DONE = 4'd8,  // Clear MAC, handle column/row tracking
               SHIFT_ADDR = 4'd9,  // Prepare addresses for row shifting
               MEM_WAIT = 4'd10, // Wait state for BRAM read during shift
               SHIFT_DATA = 4'd11, // Shift data (A2->A1, A3->A2, new A->A3)
               DONE = 4'd12; // Convolution complete flag

    reg wen_A1, wen_A2, wen_A3;
    wire signed [7:0] kernel [0:2][0:2];
    reg [16:0] count,count_2,count_3;
    reg [7:0] address_A1,din_A1,address_A2,din_A2,address_A3,din_A3;
    wire [7:0] dout_A1, dout_A2, dout_A3;
    reg [3:0] state, next_state;
    
    
    // Edge Detection kernal
    assign kernel[0][0] = 8'd0; assign kernel[0][1] = 8'd1;  assign kernel[0][2] = 8'd0; 
    assign kernel[1][0] = 8'd1; assign kernel[1][1] = -8'd4;  assign kernel[1][2] = 8'd1;
    assign kernel[2][0] = 8'd0; assign kernel[2][1] = 8'd1;  assign kernel[2][2] = 8'd0; 
    
    
    //BRAM initialization
    BRAM A1(
        .clka(clk_2), .wea(wen_A1), .addra(address_A1),
        .dina(din_A1), .douta(dout_A1)
    );
        
    BRAM A2(
        .clka(clk_2), .wea(wen_A2), .addra(address_A2),
        .dina(din_A2), .douta(dout_A2)
    );
        
    BRAM A3(
        .clka(clk_2), .wea(wen_A3), .addra(address_A3),
        .dina(din_A3), .douta(dout_A3)
    );   
     
    //Sequential Block
    always @(posedge clk) begin
        if(rst) begin
            state <= INIT;
            din_A1 <= 8'd0;
            din_A2 <= 8'd0;
            din_A3 <= 8'd0;
            wen_A1 <= 1'b0;
            wen_A2 <= 1'b0;
            wen_A3 <= 1'b0;
            address_A1 <= 8'd0;
            address_A2 <= 8'd0; 
            address_A3 <= 8'd0;
            done <= 1'b0; 
            ready <= 1'b0; 
            out_ready <= 1'b0;
            mac <= 20'd0;
        end
        else begin
            state <= next_state;
            case(state) 
                INIT: begin
                    din_A1 <= 8'd0; 
                    din_A2 <= 8'd0; 
                    din_A3 <= 8'd0;
                    wen_A1 <= 1'b1; 
                    wen_A2 <= 1'b0; 
                    wen_A3 <= 1'b0;
                    address_A1 <= 8'd0; 
                    address_A2 <= 8'd0; 
                    address_A3 <= 8'd0;
                    done <= 1'b0; 
                    ready <= 1'b1; 
                    mac <= 20'd0;
                end
                
                LOAD_A1: begin
                    address_A1 <= count; 
                    din_A1 <= A; 
                    wen_A1 <= 1'b1;   
                end
                      
                LOAD_A2: begin
                    address_A2 <= count; 
                    din_A2 <= A; 
                    wen_A1 <= 1'b0; 
                    wen_A2 <= 1'b1;
                end                      
                
                LOAD_A3: begin
                    address_A3 <= count; 
                    din_A3 <= A; 
                    wen_A2 <= 1'b0; 
                    wen_A3 <= 1'b1;
                    if(count == M - 1'b1) 
                        ready <= 1'b0;
                    else 
                        ready <= 1'b1;
                end
                
                PREP_MAC: begin
                    address_A1 <= 8'd0;
                    address_A2 <= 8'd0; 
                    address_A3 <= 8'd0;
                    wen_A1 <= 1'b0; 
                    wen_A2 <= 1'b0; 
                    wen_A3 <= 1'b0;
                end
                
                SET_ADDR: begin
                    address_A1 <= count + count_2; 
                    address_A2 <= count + count_2; 
                    address_A3 <= count + count_2;
                end
                
                WAIT_MEM: begin
                    // Wait for BRAM read data to be valid
                end
                
                MAC_OP: begin 
                    mac <= mac + ($signed({1'b0, dout_A1}) * kernel[0][count]) +
                                 ($signed({1'b0, dout_A2}) * kernel[1][count]) +
                                 ($signed({1'b0, dout_A3}) * kernel[2][count]);
                    if (count == N - 1'b1)
                        out_ready <= 1'b1;
                    else 
                        out_ready <= 1'b0;
                end
                
                MAC_DONE: begin 
                    mac <= 20'd0; 
                    out_ready <= 1'b0;
                end
                      
                SHIFT_ADDR: begin
                    wen_A1 <= 1'b0; 
                    wen_A2 <= 1'b0; 
                    wen_A3 <= 1'b0;
                    address_A1 <= count; 
                    address_A2 <= count; 
                    address_A3 <= count;
                    ready <= 1'b0;
                end   
                
                MEM_WAIT: begin
                    ready <= 1'b1; 
                end
                
                SHIFT_DATA: begin 
                    ready <= 1'b0;
                    wen_A1 <= 1'b1; 
                    wen_A2 <= 1'b1; 
                    wen_A3 <= 1'b1;
                    din_A1 <= dout_A2; 
                    din_A2 <= dout_A3; 
                    din_A3 <= A;
                end
                
                DONE: done <= 1'b1;
                
                default: begin
                    state <= INIT;
                    din_A1 <= 8'd0; 
                    din_A2 <= 8'd0; 
                    din_A3 <= 8'd0;
                    wen_A1 <= 1'b0; 
                    wen_A2 <= 1'b0; 
                    wen_A3 <= 1'b0;
                    address_A1 <= 8'd0; 
                    address_A2 <= 8'd0; 
                    address_A3 <= 8'd0;
                    done <= 1'b0; 
                    ready <= 1'b0; 
                    mac <= 20'd0; 
                    out_ready <= 1'b0;
                end
            endcase            
        end
    end
   
    // Combinational Block
    always @(*) begin
        case(state)
            INIT: next_state = LOAD_A1;
            LOAD_A1: next_state = (count == M - 1'b1) ? LOAD_A2 : LOAD_A1;
            LOAD_A2: next_state = (count == M - 1'b1) ? LOAD_A3 : LOAD_A2;
            LOAD_A3: next_state = (count == M - 1'b1) ? PREP_MAC : LOAD_A3;
            PREP_MAC: next_state = SET_ADDR;
            SET_ADDR: next_state = WAIT_MEM;
            WAIT_MEM: next_state = MAC_OP;
            MAC_OP: next_state = (count == N - 1) ? MAC_DONE : SET_ADDR; // Loop N times
            MAC_DONE: next_state = (count_2 == M - N) ? SHIFT_ADDR : SET_ADDR; // Loop across row
            SHIFT_ADDR: next_state = (count_3 == M - N + 1'b1) ? DONE : (count == M) ? PREP_MAC : MEM_WAIT;
            MEM_WAIT: next_state = SHIFT_DATA;
            SHIFT_DATA: next_state = SHIFT_ADDR;
            DONE: next_state = DONE;
            default: next_state = INIT;
        endcase
    end
    
    // Counter logic
    always @(posedge clk) begin
        case(state)
            INIT: begin
                count <= 9'd0; count_2 <= 9'd0; count_3 <= 9'd0;
            end
            LOAD_A1, LOAD_A2, LOAD_A3: 
                count <= (count == M - 1'b1) ? 9'd0 : count + 1'b1;
                
            PREP_MAC: count <= 9'd0;
            SET_ADDR: ; 
            WAIT_MEM: ; 
            
            MAC_OP: 
                count <= (count == N - 1'b1) ? 9'd0 : count + 1'b1;
                
            MAC_DONE: begin 
                if (count_2 == M - N) begin
                    count_3 <= count_3 + 1'b1; // Increment row shift counter                      
                end
                count_2 <= count_2 + 1'b1;     // Increment window position across the row
                count <= 9'd0;                 // Reset kernel index counter
            end
            
            MEM_WAIT: count <= count + 1'd1;
            
            SHIFT_DATA: count_2 <= 9'd0;
        endcase
    end  
    
endmodule
