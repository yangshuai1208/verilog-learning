initial begin
    data = 8'b10110010;
    sel = 1;

    #10;

    if (high_data === 4'b1011 &&
        low_data  === 4'b0010 &&
        parity    === 1'b0    &&
        result    === 4'b1011)
        $display("TEST 1: PASS");
    else
        $display("TEST 1: FAIL");

    sel = 0;

    #10;

    if (result === 4'b0010)
        $display("TEST 2: PASS");
    else
        $display("TEST 2: FAIL");

    $finish;
end 	