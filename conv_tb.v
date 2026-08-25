`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/13/2026 01:43:38 PM
// Design Name: 
// Module Name: conv_tb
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


module conv_tb(

    );
    
    reg clk,clk_2,rst;
    reg [7:0] val_in;
    wire done,ready;
    wire signed [19:0] mac;
    wire out_ready;
    
    conv DUT(
        .clk(clk),
        .clk_2(clk_2),
        .rst(rst),
        .A(val_in),
        .mac(mac),
        .done(done),
        .ready(ready),
        .out_ready(out_ready)
        );
        
    integer file_in,file_out,r;
    
    initial begin
        clk=1'b0;
        clk_2=1'b1;
        rst=1'b1;
        file_in=$fopen("cameraman.txt","r");
        file_out=$fopen("conv_output.txt","w");
        if(file_in == 0) begin
            $display("File not opened");
            $finish;
        end
        else
            $display("File open");
    end
     
     
    always #10 clk=~clk;
    always #5 clk_2=~clk_2;
    
    initial begin
        #100 rst=1'b0;
    end
    
    always @(posedge clk) begin
        if(rst) begin
            val_in=8'b0;            
        end
        else begin
            if(!$feof(file_in) && ready)
                r=$fscanf(file_in,"%d",val_in);
            else 
                val_in=8'b0;
        end
    end
    
    always @(posedge clk) begin
        if(out_ready)
            $fdisplay(file_out, "%d", mac);
    end
    
    always @(posedge clk) begin
        if (done) begin
            $fclose(file_in);
            $fclose(file_out);
            $finish;
        end
    end
    
endmodule
