module apb_master(
input [8:0] apb_write_paddr,
input [8:0] apb_read_paddr,
input [7:0] apb_write_data,
input [7:0] prdata,
input pclk,
input presetn,
input write,
input transfer,
input pready,

input pslverr,

output psel1,
output psel2,
output reg penable,
output reg [8:0] paddr,
output reg pwrite,
output reg [7:0] pwdata,
output reg [7:0] apb_read_data_out,

output reg error_status
);

reg [1:0] present_state;
reg [1:0] next_state;

localparam [1:0]    IDLE    = 2'b00,
                    SETUP   = 2'b01,
                    ACCESS  = 2'b10;

assign {psel1,psel2} = (present_state != IDLE) ? (paddr[8] ? 2'b01 : 2'b10) : 2'b00;

always @(posedge pclk or negedge presetn) 
begin
    if(!presetn)
        present_state <= IDLE;
    else
        present_state <= next_state;    
end

always @(*)
begin 
    penable     = 1'b0;
    next_state  = IDLE;

    if(present_state == ACCESS) 
        penable = 1'b1;

    case(present_state)
    
    IDLE : 
    begin 
        if(!transfer)
            next_state = IDLE;
        else
            next_state = SETUP; 
    end

    SETUP :
    begin 
        next_state = ACCESS;
    end

    ACCESS :
    begin
        if(pready) 
            next_state = IDLE;
        else
            next_state = ACCESS;
    end

    default : next_state = IDLE;
    endcase
end

always @(posedge pclk or negedge presetn) 
begin 

    if (!presetn) 
    begin 
        paddr   <= 9'b0;
        pwdata  <= 8'b0;
        pwrite  <= 1'b0; 
        error_status <= 1'b0;

        apb_read_data_out <= 8'b0;
    end
    else if((present_state == IDLE) && (transfer))
    begin 
        error_status <= 1'b0;

        if (write) 
        begin
            paddr   <= apb_write_paddr;
            pwdata  <= apb_write_data;
            pwrite  <= 1'b1;
        end
        else 
        begin 
            paddr   <= apb_read_paddr;
            pwrite  <= 1'b0;
        end
    end

    else if((present_state == ACCESS) && pready)
    begin
        error_status    <= pslverr;
        if(!pwrite)
            apb_read_data_out <= prdata;
    end
end 
endmodule