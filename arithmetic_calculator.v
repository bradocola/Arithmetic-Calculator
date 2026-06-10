module arithmetic_calculator( 
    input wire [2:0] num,        
    input wire [1:0] operator,        
    input wire clk,
    output [6:0] currentnum, 
    output reg [6:0] result1,
    output reg [6:0] result2,
    output reg [6:0] result3, 
    output wire DZ,
    output wire NZ,
    output wire SN     
);
    // Internal signals
    reg [3:0] hundreds, tens, ones;
    reg Sign;
    reg [8:0] new;
    reg [8:0] saved_number;    // Store the first number
    reg [8:0] calc_result;     // Result from operation
    reg [11:0] bcd_result;
    reg DZF;                   // Division by zero flag
    reg NF;                    // Negative result flag
    reg ZF;                    // Zero result flag
    reg [2:0] counter;
        function [11:0] binary_to_bcd;
    input [7:0] binary_in;
    reg [3:0] hundreds, tens, ones;
    reg [7:0] temp_binary;
    reg [8:0] temp_add; // For perform_addition
    integer i;
    begin
        // Initialize
        hundreds = 4'd0;
        tens = 4'd0;
        ones = 4'd0;
        temp_binary = binary_in;
        
        // Double dabble algorithm
        for (i = 7; i >= 0; i = i - 1) begin
            // Add 3 to hundreds if >= 5
            if (hundreds >= 5) begin
                temp_add = perform_addition({1'b0, 4'b0000, hundreds}, {1'b0, 4'b0000, 4'b0011});
                hundreds = temp_add[3:0];
            end
            
            // Add 3 to tens if >= 5
            if (tens >= 5) begin
                temp_add = perform_addition({1'b0, 4'b0000, tens}, {1'b0, 4'b0000, 4'b0011});
                tens = temp_add[3:0];
            end
            
            // Add 3 to ones if >= 5
            if (ones >= 5) begin
                temp_add = perform_addition({1'b0, 4'b0000, ones}, {1'b0, 4'b0000, 4'b0011});
                ones = temp_add[3:0];
            end
                
            // Shift left
            hundreds = {hundreds[2:0], tens[3]};
            tens = {tens[2:0], ones[3]};
            ones = {ones[2:0], temp_binary[7]};
            temp_binary = {temp_binary[6:0], 1'b0};
        end
        
        binary_to_bcd = {hundreds, tens, ones};
    end
endfunction

// Function to decode BCD to seven segment
function [6:0] seven_segment;
    input [3:0] binary_in;
    begin
        case (binary_in)
            4'b0000: seven_segment = 7'b1000000; // 0
            4'b0001: seven_segment = 7'b1111001; // 1
            4'b0010: seven_segment = 7'b0100100; // 2
            4'b0011: seven_segment = 7'b0110000; // 3
            4'b0100: seven_segment = 7'b0011001; // 4
            4'b0101: seven_segment = 7'b0010010; // 5
            4'b0110: seven_segment = 7'b0000010; // 6
            4'b0111: seven_segment = 7'b0111000; // 7
            4'b1000: seven_segment = 7'b0000000; // 8
            4'b1001: seven_segment = 7'b0010000; // 9
            default: seven_segment = 7'b1111111; // Blank/Error
        endcase
    end
endfunction

// Original arithmetic functions
function [7:0] divide_by_3;
    input [7:0] dividend;
    reg [7:0] quotient;
    reg [7:0] remainder;
    integer i;
    begin
        quotient = 8'b00000000;   
        remainder = dividend;      
        for (i = 0; i < 85; i = i + 1) begin
            if (remainder >= 3) begin
                // Replace remainder = remainder - 3 with perform_subtraction
                remainder = perform_subtraction(remainder, 3);
                // Replace quotient = quotient + 1 with perform_addition
                quotient = perform_addition(quotient, 1);
            end
        end
        divide_by_3 = quotient;
    end
endfunction

// Function to perform division operations
function [9:0] perform_division;
    input [8:0] PreIn;
    input [2:0] NextIn;
    reg [8:0] result_temp;
    reg zero_flag_temp;
    reg [7:0] temp_result;
    begin
        zero_flag_temp = 0;
        
        if (PreIn[8] ^ NextIn[2])  
            result_temp[8] = 0;
        else
            result_temp[8] = 1;

        case (NextIn[1:0])
            2'b00: begin
                result_temp = 9'b000000000;
                zero_flag_temp = 1;
            end
            2'b01: begin
                result_temp[7:0] = PreIn[7:0];
            end
            2'b10: begin
                result_temp[7:0] = PreIn[7:0] >> 1; 
            end
            2'b11: begin
                temp_result = divide_by_3(PreIn[7:0]);
                result_temp[7:0] = temp_result;
            end
            default: begin
                result_temp = 9'b000000000;
            end
        endcase
        
        perform_division = {zero_flag_temp, result_temp};
    end
endfunction

// Function to perform subtraction
function [8:0] perform_subtraction;
    input [8:0] num1;
    input [8:0] num2;
    reg [7:0] magnitude1, magnitude2, res_magnitude;
    reg borrow;
    integer i;
    begin
        magnitude1 = num1[7:0];
        magnitude2 = num2[7:0];
        borrow = 0;
        
        if (num1[8] == num2[8]) begin
            if (magnitude1 >= magnitude2) begin
                for(i = 0; i < 8; i = i + 1) begin
                    res_magnitude[i] = magnitude1[i] ^ magnitude2[i] ^ borrow;
                    borrow = (~magnitude1[i] & magnitude2[i]) | (~magnitude1[i] & borrow) | (magnitude2[i] & borrow);
                end
                perform_subtraction[8] = num1[8];
            end
            else begin
                for(i = 0; i < 8; i = i + 1) begin
                    res_magnitude[i] = magnitude2[i] ^ magnitude1[i] ^ borrow;
                    borrow = (~magnitude2[i] & magnitude1[i]) | (~magnitude2[i] & borrow) | (magnitude1[i] & borrow);
                end
                perform_subtraction[8] = ~num1[8];
            end
        end
        else begin
            borrow = 0;
            for(i = 0; i < 8; i = i + 1) begin
                res_magnitude[i] = magnitude1[i] ^ magnitude2[i] ^ borrow;
                borrow = (magnitude1[i] & magnitude2[i]) | (magnitude1[i] & borrow) | (magnitude2[i] & borrow);
            end
            perform_subtraction[8] = num1[8];
        end
        perform_subtraction[7:0] = res_magnitude;
    end
endfunction

// Function to perform addition
function [8:0] perform_addition;
    input [8:0] num1;
    input [8:0] num2;
    reg [7:0] magnitude1, magnitude2, res_magnitude;
    reg carry;
    integer i;
    begin
        magnitude1 = num1[7:0];
        magnitude2 = num2[7:0];
        carry = 0;
        
        if (num1[8] == num2[8]) begin
            for(i = 0; i < 8; i = i + 1) begin
                res_magnitude[i] = magnitude1[i] ^ magnitude2[i] ^ carry;
                carry = (magnitude1[i] & magnitude2[i]) | (magnitude1[i] & carry) | (magnitude2[i] & carry);
            end
            perform_addition[8] = num1[8];
        end
        else begin
            if (magnitude1 >= magnitude2) begin
                for(i = 0; i < 8; i = i + 1) begin
                    res_magnitude[i] = magnitude1[i] ^ magnitude2[i] ^ carry;
                    carry = (~magnitude1[i] & magnitude2[i]) | (~magnitude1[i] & carry) | (magnitude2[i] & carry);
                end
                perform_addition[8] = num1[8];
            end
            else begin
                for(i = 0; i < 8; i = i + 1) begin
                    res_magnitude[i] = magnitude2[i] ^ magnitude1[i] ^ carry;
                    carry = (~magnitude2[i] & magnitude1[i]) | (~magnitude2[i] & carry) | (magnitude1[i] & carry);
                end
                perform_addition[8] = num2[8];
            end
        end
        perform_addition[7:0] = res_magnitude;
    end
endfunction

// Function to perform multiplication
function [8:0] perform_multiplication;
    input [8:0] num1;
    input [2:0] num2; 
    reg carry;
    reg [7:0] data1, data2;
    reg [8:0] sum;
    integer i;
    begin
        carry = 0;
        sum = 8'b0;
        data1 = 8'b0;
        data2 = 8'b0;
        
        for(i = 0; i < 8; i = i + 1) begin
            data1[i] = num1[i] & num2[0];
        end
        for(i = 0; i < 7; i = i + 1) begin
            data2[i+1] = num1[i] & num2[1];
        end
        
        for(i = 0; i < 8; i = i + 1) begin
            sum[i] = data1[i] ^ data2[i] ^ carry;
            carry = (data1[i] & data2[i]) | (data1[i] & carry) | (data2[i] & carry);
        end
        
        perform_multiplication[7:0] = sum[7:0];
        perform_multiplication[8] = ~(num1[8] ^ num2[2]);
    end
endfunction
    // Initialize registers
    initial begin
        saved_number = 9'b0;
        calc_result = 9'b100000000;
        DZF = 0;
        ZF = 0;
        counter={3'b0};
		  result1=7'b1111111;
		  result2=7'b1111111;
		  result3=7'b1111111;

    end
	 assign currentnum = seven_segment({2'b0, num[1:0]});
    // Main sequential logic

    always @(posedge clk) begin
        // Convert current input to 9-bit format
        new = {num[2], 6'b000000, num[1], num[0]};
	if(counter==0)begin
	calc_result =perform_addition(9'b100000000, new);
		  counter=counter+1;
		  // Store result as saved number for next operation
        saved_number = calc_result;

        // Convert result to BCD
        bcd_result = binary_to_bcd(calc_result[7:0]);
        ones = bcd_result[3:0];
        tens = bcd_result[7:4];
        hundreds = bcd_result[11:8];
        if (calc_result[7:0] == 0) begin
            ZF = 1;
				calc_result[8]=1;
        end
        // Update displays
        result3 = seven_segment(hundreds);
        result2 = seven_segment(tens);
        result1 = seven_segment(ones);
        end else if(counter<5) begin
        // Handle zero input
        counter=counter+1;
        if (new == 9'b000000000) begin
            new = 9'b100000000;
        end
        
        // Reset flags
        DZF = 0;
        ZF = 0;

        // Perform operation between saved_number and new number
        case (operator)
            2'b00: calc_result = perform_addition(saved_number, new);
            2'b01: calc_result = perform_subtraction(saved_number, new);
            2'b10: calc_result = perform_multiplication(saved_number, num[2:0]);
            2'b11: begin
                if (num == 3'b000) begin
                    DZF = 1;
                    calc_result = 8'b01;
                end else begin
                    {DZF, calc_result} = perform_division(saved_number, num[2:0]);
                end
            end
            default: calc_result = new;
        endcase

        // Update flags based on result
        if (calc_result[7:0] == 0) begin
            ZF = 1;
				calc_result[8]=1;
        end
		  if (DZF== 1) begin
            ZF = 1;
				calc_result = 9'b100000000;
        end
        // Store result as saved number for next operation
        saved_number = calc_result;

        // Convert result to BCD
        bcd_result = binary_to_bcd(calc_result[7:0]);
        ones = bcd_result[3:0];
        tens = bcd_result[7:4];
        hundreds = bcd_result[11:8];

        // Update displays
        result3 = seven_segment(hundreds);
        result2 = seven_segment(tens);
        result1 = seven_segment(ones);
    end else if (counter==3'b101)begin
	 counter=3'b000;
	 result1=7'b1111111;
    result2=7'b1111111;
	 result3=7'b1111111;
	 calc_result=9'b100000000;
	 DZF=0;
	 ZF=0;
	 end
    end
    // Output assignments
    assign DZ = DZF;
    assign SN = ~calc_result[8];
    assign NZ = ZF;

endmodule
