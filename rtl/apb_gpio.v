module apb_gpio(
input pclk,
input presetn,
input psel,
input penable,
input pwrite,
input [8:0] paddr,
input [7:0] pwdata,

input [7:0] GPIO_IN,

output reg [7:0] prdata,
output pready,
output pslverr,

output [7:0] GPIO_OUT
);

reg [7:0] gpio_data_reg;
reg [7:0] gpio_dir_reg;

assign pready = 1'b1;
assign pslverr = 1'b0;

assign GPIO_OUT = gpio_data_reg & gpio_dir_reg;

always @(posedge pclk or negedge presetn)
begin 
    if(!presetn)
    begin
        gpio_data_reg   <= 8'b0;
        gpio_dir_reg    <= 8'b0;
    end
    else
    begin 
        if(psel && penable && pwrite && pready)
        begin 
            case(paddr)
                9'b000000000 : gpio_data_reg    <= pwdata;
                {6'b0,3'b100} : gpio_dir_reg    <= pwdata; 
            endcase
        end
    end
end

always @(*)
begin 
    prdata = 8'b0;
    if((!pwrite) && (psel) && (penable))
    begin 
        case(paddr)
            9'h000 : prdata = gpio_data_reg;
            9'h004 : prdata = gpio_dir_reg;
            9'h008 : prdata = GPIO_IN;
        endcase
    end
end

endmodule