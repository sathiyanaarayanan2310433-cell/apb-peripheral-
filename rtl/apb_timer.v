module apb_timer(
input pclk,
input presetn,

input psel,
input penable,

input pwrite,
input [8:0] paddr,
input [7:0] pwdata,

output reg [7:0] rdata,
output pready,
output pslverr
);

reg [7:0] timer_load;
reg [7:0] timer_count;
reg timer_busy;
reg timer_done;
reg [7:0] timer_result;

reg [1:0] timer_state;
reg [1:0] next_state;

wire start_cmd;
wire start_access;

wire invalid_addr;
wire zero_load_start;
wire invalid_read;
wire invalid_write;

parameter IDLE  = 2'b00;
parameter COUNT = 2'b01;
parameter DONE  = 2'b10;

assign start_cmd        = (psel && penable && pwrite && (paddr == 9'h104) && pwdata[0] && (timer_load != 8'b0));
assign start_access     = (psel && penable && pwrite && (paddr == 9'h104) && pwdata[0]);
assign invalid_addr     = ((paddr != 9'h100) && (paddr != 9'h104) && (paddr != 9'h108) && (paddr != 9'h10C));
assign zero_load_start  = (start_access && (timer_load == 8'b0));
assign invalid_read     = (psel && penable && !pwrite && (paddr == 9'h104));
assign invalid_write    = (psel && penable && pwrite && ((paddr == 9'h108) || (paddr == 9'h10C)));

assign pready           = (start_access && (timer_load != 8'b0)) ? (timer_state == DONE) : 1'b1;

assign pslverr          = psel && penable && pready && (invalid_addr || zero_load_start || invalid_read || invalid_write);

always @(*) 
begin 

    next_state = timer_state;

    case(timer_state)
        
        IDLE : 
        begin 
            if(start_cmd)
            begin 
                next_state  = COUNT;
            end
        end

        COUNT : 
        begin 
            if(timer_count <= 8'b1)
                next_state  = DONE;
        end

        DONE :
        begin 
            if(pready && psel && penable) 
                next_state  = IDLE;
        end

    endcase

end 

always @(posedge pclk or negedge presetn)
begin 
    if(!presetn) 
    begin
        timer_state <= IDLE;
        timer_load  <= 8'b0;
        timer_count <= 8'b0;
        timer_busy  <= 1'b0;
        timer_done  <= 1'b0;
        timer_result<= 8'b0;
    end
    else 
    begin 
        timer_state <= next_state;

        if(psel && penable && pwrite && pready && (paddr == 9'h100))
        begin 
            timer_load  <= pwdata;
        end

        if((timer_state == IDLE) && start_cmd)
        begin 
            timer_count <= timer_load;
            timer_busy  <= 1'b1;
            timer_done  <= 1'b0;
        end
        else if((timer_state == COUNT))
        begin 
            if(timer_count > 8'b0)
                timer_count <= timer_count - 1'b1;

            if(timer_count <= 8'd1)
            begin 
                timer_result <= timer_load;
                timer_busy  <= 1'b0;
                timer_done  <= 1'b1;
            end
        end
    end
end

always @(*) 
begin 
    rdata   = 8'b0;

    if(psel && penable && !pwrite)
    begin 
        case(paddr)
            9'h100  : rdata = timer_load;
            9'h108  : rdata = {6'b0 , timer_done, timer_busy};
            9'h10C  : rdata = timer_result;
            default : rdata = 8'b0; 
        endcase
    end

end

endmodule