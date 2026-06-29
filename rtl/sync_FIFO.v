module sync_FIFO #(parameter WIDTH = 8 ,  parameter DEPTH = 1024)
(input clk , input rst , input read_en,input write_en ,  input [WIDTH-1:0] write_data ,output reg [WIDTH-1:0] read_data,
 output reg [$clog2(DEPTH)-1:0] read_ptr, output reg [$clog2(DEPTH)-1:0] write_ptr);

reg [WIDTH-1:0] mem [0:DEPTH-1];
reg [$clog2(DEPTH)-1:0] next_write_ptr;
reg [$clog2(DEPTH)-1:0] next_read_ptr;
reg full_flag;
reg empty_flag;
reg almost_full_flag;
reg almost_empty_flag;


//next_read and write pointers (logic must be combinational )
always@(*) begin
    next_read_ptr = (read_ptr == DEPTH-1)? 0:read_ptr + 1;
    next_write_ptr = (write_ptr == DEPTH-1)? 0:write_ptr + 1;
end

// read write operations of FIFO
always@(posedge clk) begin 
    if(rst) begin
        read_data <= 0;
    end 
    else if(read_en && !empty_flag) begin
        read_data <= mem[read_ptr];
    end 
    else begin
        read_data <= read_data; //hold data
    end

    if(write_en && (!full_flag || read_en)) begin
        mem[write_ptr] <= write_data;
    end
end


//full and empty flag detection , this is combinational as otherwise there is a one cycle delay 
always@(*) begin
    empty_flag = (read_ptr == write_ptr);
    full_flag = (next_write_ptr == read_ptr );    //by using this statement we are essentially leaving one slot of the 8 available slots empty , so we can avoid ambiguity between full and empty because the pointer values will be same
    almost_empty_flag = ((read_ptr + 2) % DEPTH == write_ptr);
    almost_full_flag = ((write_ptr + 2 ) % DEPTH == read_ptr);
end


//pointer logic ( pointers are counters)
always@(posedge clk) begin
    if(rst) begin
        read_ptr <= 0;
    end
    else if(read_en && !empty_flag) begin
        if(read_ptr == DEPTH-1) begin
            read_ptr <= 0;
        end
        else begin
            read_ptr <= read_ptr + 1;
        end
    end
end


always@(posedge clk) begin
    if(rst) begin
        write_ptr <= 0;
    end
    else if(write_en  && (!full_flag || read_en)) begin
        if(write_ptr == DEPTH-1) begin
            write_ptr <= 0;
        end
        else begin
            write_ptr <= write_ptr + 1;
        end
    end
    else begin
        write_ptr <= write_ptr;
    end
end

//additional intilization block to avoid X propagation
initial begin
    read_ptr = 0;
    write_ptr = 0;
    read_data = 0;
    full_flag = 0;
    empty_flag = 1;
    almost_full_flag = 0;
    almost_empty_flag = 0;           //this initial block is important because..even though reset does ensure X propogation does
                                    // not occur, reset only asserts at positive edge of clk , when the clk=0 , there is no
                                    // reset asserted hence registers that were used in  combinational logic like empty,full,empty_ptr etc
                                    //started with X , hence we must sometimes use an initilization block in such situations
end                                 //NOTE: intital block is for simulation sanity , for real hardware we use reset. 

endmodule
