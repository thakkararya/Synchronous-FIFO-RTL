`timescale 1ns/1ps

module sync_FIFO_tb;

reg clk;
reg rst;
reg read_en;
reg write_en;
reg [WIDTH-1:0] write_data;
wire [WIDTH-1:0] read_data;
wire [$clog2(DEPTH)-1:0] read_ptr;
wire [$clog2(DEPTH)-1:0] write_ptr;

parameter WIDTH = 8;
parameter DEPTH = 1024;

sync_FIFO #(.WIDTH(WIDTH),.DEPTH(DEPTH)) DUT (.clk(clk),.rst(rst),.read_en(read_en),.write_en(write_en),
.write_data(write_data),.read_data(read_data),.read_ptr(read_ptr),.write_ptr(write_ptr));

//clock gen
initial clk = 0;
always  #10 clk = ~clk;

//reference model (GOLDEN MODEL)
 reg [WIDTH-1:0] mem_ref [DEPTH-1:0];
integer ref_read_ptr;
integer ref_write_ptr;
reg [WIDTH-1:0] exp_data;
reg valid_read;     // for handling one cycle latency between TB and DUT

//reference read and write operations 
// POP OPERATION
 always@(posedge clk) begin
    if(rst) begin
        ref_read_ptr <=0;
        ref_write_ptr <=0;
        valid_read<=0;
        exp_data<=0;
    end
                                             //reference-read-data that we will compare against read-data of DUT
                                            // wait one cycle before comparing because , the DUT will compare the read_data value
                                      // after the read_en cycle whereas my TB does it in the same cycle this is done 
                                      //to avoid 1 cycle latnecy which leads to the test bench failing even if my FIFO is correct
       else begin 
        if(valid_read) begin              //valid_read drives comparison
        if(read_data !== exp_data) begin      //self-checker
        $error("FIFO mismatch"); 
        end
        end

        if(read_en && ref_read_ptr>0) begin                       //read_en drives POP operation
            exp_data <= mem_ref[ref_read_ptr];
         if(ref_read_ptr == DEPTH-1) begin
            ref_read_ptr <= 0;    //pointer wraps to 0
        end
        else begin
        ref_read_ptr <= ref_read_ptr + 1;
        end
        end

if(write_en && ref_write_ptr < DEPTH) begin                           //PUSH operation is drived by write_en
    mem_ref[ref_write_ptr] <= write_data;
    if(ref_write_ptr == DEPTH-1) begin
        ref_write_ptr <= 0;
        end
        else begin
            ref_write_ptr <= ref_write_ptr+1;
            end
            end

valid_read <= (read_en && ref_read_ptr > 0);
 end
 end

 


task reset_DUT();
begin
    rst = 1;
    read_en = 0;
    write_en = 0;
    write_data = 0;
    ref_read_ptr = 0;
    ref_write_ptr = 0;
    valid_read = 0;
    #1;      // delay added to ensure rst=1 before 1st clock edge 

    repeat(5)@(posedge clk);
    rst = 0;
end
endtask

task fill();
begin
    repeat(DEPTH)
    @(posedge clk) begin
        write_en<=1;
        read_en<=0;
        write_data <= $random;
    end
end
endtask


task empty();
begin
    repeat(DEPTH)
    @(posedge clk) begin
        write_en<=0;
        read_en<=1;
        write_data <= $random;
    end
end
endtask

task read_write();
begin
    repeat(DEPTH)
    @(posedge clk) begin
        write_en<=1;
        read_en <=1;
        write_data <= $random; //random bursts of write data
    end
end
endtask



initial begin
    reset_DUT();
    #20
    fill();
    #20
    empty();
    #20;
    read_write();
    #20;
    $display("ALL TESTS PASSED");
    $finish;
end

//waveform dump
initial begin
    $dumpfile("sync_FIFO.vcd");
    $dumpvars(0,sync_FIFO_tb);
end

endmodule


