`timescale 1ns/1ps

module tb_apb_subsystem;

    // Testbench signals
    reg         pclk;
    reg         presetn;
    reg  [8:0]  addr;
    reg  [7:0]  wdata;
    reg         write;
    reg         transfer;
    reg  [7:0]  GPIO_IN;

    wire [7:0]  GPIO_OUT;
    wire [7:0]  rdata;
    wire        error_status;

    // DUT
    apb_subsystem DUT (
        .pclk(pclk),
        .presetn(presetn),
        .addr(addr),
        .wdata(wdata),
        .write(write),
        .transfer(transfer),
        .GPIO_IN(GPIO_IN),
        .GPIO_OUT(GPIO_OUT),
        .rdata(rdata),
        .error_status(error_status)
    );

    // 100 MHz clock
    initial pclk = 1'b0;
    always #5 pclk = ~pclk;

    always @(posedge pclk) 
    begin
    if (DUT.psel2 && DUT.penable) begin
        $display("Timer ACCESS: count=%0d state=%0d busy=%b done=%b pready=%b",
                 DUT.TIMER.timer_count,
                 DUT.TIMER.timer_state,
                 DUT.TIMER.timer_busy,
                 DUT.TIMER.timer_done,
                 DUT.pready);
    end
    end

    // APB write task
    task apb_write;
        input [8:0] address;
        input [7:0] data;
        begin
            wait (DUT.MASTER.present_state == 2'b00);

            @(negedge pclk);
            addr     = address;
            wdata    = data;
            write    = 1'b1;
            transfer = 1'b1;

            @(negedge pclk);
            transfer = 1'b0;

            wait (DUT.penable && DUT.pready);
                @(posedge pclk);
            #1;

            if (error_status)
                $display("WRITE ERROR: addr=%h data=%h", address, data);
            else
                $display("WRITE PASS: addr=%h data=%h", address, data);

            @(negedge pclk);
        end
    endtask

    // APB read task
    task apb_read;
        input [8:0] address;
        input [7:0] expected;
        begin
            wait (DUT.MASTER.present_state == 2'b00);

            @(negedge pclk);
            addr     = address;
            write    = 1'b0;
            transfer = 1'b1;

            @(negedge pclk);
            transfer = 1'b0;

            wait (DUT.penable && DUT.pready);
                @(posedge pclk);
            #1;

            if (rdata !== expected)
                $display("READ FAIL: addr=%h expected=%h got=%h",
                         address, expected, rdata);
            else
                $display("READ PASS: addr=%h data=%h", address, rdata);

            if (error_status)
                $display("READ ERROR STATUS: addr=%h", address);

            @(negedge pclk);
        end
    endtask

    initial begin
        // Initialize
        presetn  = 1'b0;
        addr     = 9'b0;
        wdata    = 8'b0;
        write    = 1'b0;
        transfer = 1'b0;
        GPIO_IN  = 8'h3C;

        repeat (3) @(negedge pclk);
        presetn = 1'b1;

        // ---------------- GPIO tests ----------------
        apb_write(9'h000, 8'hA5); // GPIO data
        apb_write(9'h004, 8'hFF); // GPIO direction
        if (GPIO_OUT !== 8'hA5)
            $display("GPIO OUTPUT FAIL: expected A5, got %h", GPIO_OUT);
        else
            $display("GPIO OUTPUT PASS: %h", GPIO_OUT);

        apb_read(9'h000, 8'hA5); // GPIO data read
        apb_read(9'h004, 8'hFF); // GPIO direction read
        apb_read(9'h008, 8'h3C); // GPIO input read

        // ---------------- Timer tests ----------------
        apb_write(9'h100, 8'h03); // Timer load
        apb_write(9'h104, 8'h01); // Start timer
        $display("Timer start transaction returned to testbench");

        // Timer may take several cycles; wait until it finishes.
        wait (DUT.TIMER.timer_done == 1'b1);
        $display("Timer done wait completed");

        $display("About to read Timer status");
        apb_read(9'h108, 8'h02); // Status: done=1, busy=0
        apb_read(9'h10C, 8'h03); // Result

        // ---------------- Error tests ----------------
        apb_read(9'h110, 8'h00); // Invalid address
        if (!error_status)
            $display("ERROR TEST FAIL: invalid address not reported");
        else
            $display("ERROR TEST PASS: invalid address");

        // Read from write-only TIMER_CONTROL register
        apb_read(9'h104, 8'h00);

        if (!error_status)
            $display("ERROR TEST FAIL: write-only read not reported");
        else
            $display("ERROR TEST PASS: write-only read");

        apb_write(9'h108, 8'h55); // Write to read-only status
        if (!error_status)
            $display("ERROR TEST FAIL: read-only write not reported");
        else
            $display("ERROR TEST PASS: read-only write");

        // Write to read-only TIMER_RESULT register
        apb_write(9'h10C, 8'h55);

        if (!error_status)
            $display("ERROR TEST FAIL: read-only write not reported");
        else
            $display("ERROR TEST PASS: TIMER_RESULT write rejected");
        
        if (DUT.TIMER.timer_result == 8'h03)
            $display("DATA INTEGRITY PASS: timer_result unchanged");
        else
            $display("DATA INTEGRITY FAIL: timer_result modified");

        // ---------------- Reset test ----------------
        apb_write(9'h100, 8'h0A);
        apb_write(9'h104, 8'h01);

        repeat (3) @(negedge pclk);
        presetn = 1'b0;
        repeat (2) @(negedge pclk);
        presetn = 1'b1;

        if (DUT.TIMER.timer_count !== 8'h00)
            $display("RESET FAIL: timer_count=%h", DUT.TIMER.timer_count);
        else
            $display("RESET PASS: timer_count cleared");

        $display("Subsystem testbench completed.");
        $finish;
    end

    // Timeout guard
    initial begin
        #100000;
        $display("TIMEOUT: simulation did not complete");
        $finish;
    end

endmodule