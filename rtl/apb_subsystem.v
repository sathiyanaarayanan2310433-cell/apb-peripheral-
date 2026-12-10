module apb_subsystem(
input pclk,
input presetn,
input [8:0] addr,
input [7:0] wdata,
input write,
input transfer,
input [7:0] GPIO_IN,

output [7:0] GPIO_OUT,
output [7:0] rdata,
output error_status 
);

wire [8:0] paddr;
wire [7:0] pwdata;
wire pwrite;
wire penable;

wire psel1;
wire psel2;

wire [7:0] gpio_prdata, timer_prdata;
wire gpio_pready, timer_pready;
wire gpio_pslverr, timer_pslverr;

reg [7:0] prdata;
reg pready;
reg pslverr; 

apb_master MASTER(
.pclk(pclk),
.presetn(presetn),
.apb_write_paddr(addr),
.apb_read_paddr(addr),
.apb_write_data(wdata), 
.prdata(prdata),
.write(write),
.transfer(transfer),
.pready(pready),
.pslverr(pslverr),

.psel1(psel1),
.psel2(psel2),
.penable(penable),
.paddr(paddr),
.pwrite(pwrite),
.pwdata(pwdata),
.apb_read_data_out(rdata),

.error_status(error_status)
);

apb_gpio GPIO(
.pclk(pclk),
.presetn(presetn),
.psel(psel1),
.penable(penable),
.pwrite(pwrite),
.paddr(paddr),
.pwdata(pwdata),
.GPIO_IN(GPIO_IN),

.prdata(gpio_prdata),
.pready(gpio_pready),
.pslverr(gpio_pslverr),
.GPIO_OUT(GPIO_OUT)
);

apb_timer TIMER(
.pclk(pclk),
.presetn(presetn),
.psel(psel2),
.penable(penable),
.pwrite(pwrite),
.paddr(paddr),
.pwdata(pwdata),

.rdata(timer_prdata),
.pready(timer_pready),
.pslverr(timer_pslverr)
);  

always @(*) 
begin 
    prdata  = 8'b0;
    pready  = 1'b1;
    pslverr = 1'b0;
    if(psel1)
    begin
        prdata  = gpio_prdata;
        pready  = gpio_pready;
        pslverr = gpio_pslverr;
    end
    else if(psel2)
    begin 
        prdata  = timer_prdata;
        pready  = timer_pready;
        pslverr = timer_pslverr;
    end
end


endmodule