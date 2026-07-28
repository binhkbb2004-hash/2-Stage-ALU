class Scoreboard;
	string   name;
	Packet pkt_sent = new();	
	OutputPacket   pkt2cmp = new();

	typedef mailbox #(Packet) out_box_type;
	out_box_type driver_mbox;	// mailbox for Packet objects from Drivers

	typedef mailbox #(OutputPacket) rx_box_type;
	rx_box_type 	receiver_mbox;	// mailbox for Packet objects from Receiver

	reg	[`REGISTER_WIDTH-1:0] 	aluout_chk = 0;
	reg				mem_en_chk;
	reg	[`REGISTER_WIDTH-1:0] 	memout_chk;

	reg	[`REGISTER_WIDTH-1:0]	aluin1_chk =0 , aluin2_chk=0; 
	reg	[2:0]			opselect_chk=0;
	reg	[2:0]			operation_chk=0;	
	reg	[4:0]          		shift_number_chk=0;
	reg				enable_shift_chk=0, enable_arith_chk=0;
	reg	[16:0] 			aluout_half_chk;
	reg				carry_chk = 0;

	int pass_count = 0;
	int fail_count = 0;
	
	extern function new(string name = "Scoreboard", 
						out_box_type driver_mbox = null, rx_box_type receiver_mbox = null);
	extern virtual task start();
	extern virtual task check();
	extern virtual task check_arith();
	extern virtual task check_preproc();
	extern virtual task check_shift();
	extern virtual task check_mem();
	extern virtual function void report();
endclass

function Scoreboard::new(string name, out_box_type driver_mbox, rx_box_type receiver_mbox);
	this.name = name;
	if (driver_mbox == null) 
		driver_mbox = new();
	if (receiver_mbox == null) 
		receiver_mbox = new();
	this.driver_mbox = driver_mbox;
	this.receiver_mbox = receiver_mbox;
endfunction

task Scoreboard::start();
	$display ($time, "[SCOREBOARD] Scoreboard Started");
	$display ($time, "[SCOREBOARD] Receiver Mailbox contents = %d", receiver_mbox.num());
	
	fork
		forever 
		begin
			if(receiver_mbox.try_get(pkt2cmp)) begin
				// $display ($time, "[SCOREBOARD] Grabbing Data From both Driver and Receiver");
				driver_mbox.get(pkt_sent);
				check();
			end
			else 
			begin
				#1;
			end
		end
	join_none
	//$display ($time, "[SCOREBOARD] Forking of Process Finished");
endtask

task Scoreboard::check();
	check_preproc(); 
	
	if (pkt_sent.opselect_gen == `ARITH_LOGIC) begin
		check_arith();
	end
	else if (pkt_sent.opselect_gen == `SHIFT_REG) begin
		check_shift();
	end
	else if ((pkt_sent.opselect_gen == `MEM_READ) || (pkt_sent.opselect_gen == `MEM_WRITE)) begin
		check_mem();
	end
endtask

task Scoreboard::check_arith();
	 //$display($time, "ns:  	[CHECK_ARITH] Golden Incoming Arithmetic enable = %b", enable_arith_chk);
	 $display($time, "ns:  	[CHECK_ARITH] Golden Incoming ALUIN = %h  %h ", aluin1_chk, aluin2_chk);
	 $display($time, "ns:  	[CHECK_ARITH] Golden Incoming CONTROL = %h(opselect)  %h(operation) ", opselect_chk, operation_chk);
	
	if(1 == enable_arith_chk) begin
		if ((opselect_chk == `ARITH_LOGIC))	// arithmetic
		begin
			case(operation_chk)
				`ADD : 	begin	aluout_chk = aluin1_chk + aluin2_chk; end
				`HADD: 	begin   {aluout_half_chk} = aluin1_chk[15:0] + aluin2_chk[15:0]; 
								aluout_chk = {{16{aluout_half_chk[15]}},aluout_half_chk[15:0]}; end //Code mẫu tính sai ở đây, sửa lại cho đúng 
				`SUB: 	begin   aluout_chk = aluin1_chk - aluin2_chk; end 
				`NOT: 	begin   aluout_chk = ~aluin2_chk; end 
				`AND: 	begin   aluout_chk = aluin1_chk & aluin2_chk; end
				`OR: 	begin   aluout_chk = aluin1_chk | aluin2_chk; end
				`XOR: 	begin   aluout_chk = aluin1_chk ^ aluin2_chk; end
				`LHG: 	begin   aluout_chk = {aluin2_chk[15:0],{16{1'b0}}}; end
			endcase
		end
	end	       
	else begin
		aluout_chk = 0;
	end

	// --- BỘ SO SÁNH VÀ ĐẾM PASS/FAIL TỪNG GÓI TIN ---
	if (pkt2cmp.aluout === aluout_chk) begin
		pass_count++;
		$display($time, "ns: [TC1 - ARITH] [PASS] | OP: %0d | In1: %0d, In2: %0d -> ALU_OUT: %0d", 
				operation_chk, aluin1_chk, aluin2_chk, pkt2cmp.aluout);
	end 
	else begin
		fail_count++;
		$display($time, "ns: [TC1 - ARITH] [FAIL] | OP: %0d | In1: %0d, In2: %0d", 
				operation_chk, aluin1_chk, aluin2_chk);
		$display("          => EXPECTED (Golden): ALU_OUT = %0d", aluout_chk);
		$display("          => ACTUAL   (DUT)   : ALU_OUT = %0d", pkt2cmp.aluout);
	end
endtask	

task Scoreboard::check_preproc();
	if (((pkt_sent.opselect_gen == `ARITH_LOGIC)||((pkt_sent.opselect_gen == `MEM_READ) && (pkt_sent.immp_regn_op_gen==1))) && pkt_sent.enable) begin
		enable_arith_chk = 1'b1;
	end
	else begin
		enable_arith_chk = 1'b0;
	end

	if ((pkt_sent.opselect_gen == `SHIFT_REG)&& pkt_sent.enable) begin
		enable_shift_chk = 1'b1;
	end
	else begin
		enable_shift_chk = 1'b0;
	end

	if (((pkt_sent.opselect_gen == `ARITH_LOGIC)||((pkt_sent.opselect_gen == `MEM_READ) && (pkt_sent.immp_regn_op_gen==1))) && pkt_sent.enable) begin 
		if((1 == pkt_sent.immp_regn_op_gen)) begin
			if (pkt_sent.opselect_gen == `MEM_READ) // memory read operation that needs to go to dest 
				aluin2_chk = pkt_sent.mem_data;
			else // here we assume that the operation must be a arithmetic operation
				aluin2_chk = pkt_sent.imm;
		end
		else begin
			aluin2_chk = pkt_sent.src2;
		end
	end

	if(pkt_sent.enable) begin
		aluin1_chk = pkt_sent.src1;
		operation_chk = pkt_sent.operation_gen;
		opselect_chk = pkt_sent.opselect_gen;
	end

	if ((pkt_sent.opselect_gen == `SHIFT_REG)&& pkt_sent.enable) begin
		if (pkt_sent.imm[2] == 1'b0) 
			shift_number_chk = pkt_sent.imm[10:6];
		else 
			shift_number_chk = pkt_sent.src2[4:0];
	end
	else begin
		shift_number_chk = 0;
	end
endtask

task Scoreboard::check_shift();
	if (1 == enable_shift_chk) begin
		if (opselect_chk == `SHIFT_REG) begin
			case(operation_chk)
				// 000: SHLEFTLOG - Dịch trái logic
				`SHLEFTLOG: begin
					aluout_chk = aluin1_chk << shift_number_chk;
					carry_chk = 1'b0;
				end
				
				// 001: SHLEFTART - Dịch trái số học
				`SHLEFTART: begin
					aluout_chk = $signed(aluin1_chk) <<< shift_number_chk;
					carry_chk = aluin1_chk[31]; 
				end
				
				// 010: SHRGHTLOG - Dịch phải logic
				`SHRGHTLOG: begin
					aluout_chk = aluin1_chk >> shift_number_chk;
					carry_chk = 1'b0;
				end
				
				// 011: SHRGHTART - Dịch phải số học
				`SHRGHTART: begin
					aluout_chk = $signed(aluin1_chk) >>> shift_number_chk;
					carry_chk = 1'b0;
				end
				
				default: begin
					aluout_chk = 0;
					carry_chk = 0;
				end
			endcase
		end
	end	       
	else begin
		aluout_chk = 0;
		carry_chk = 0;
	end

	// --- SO SÁNH VÀ ĐẾM PASS/FAIL TỪNG GÓI TIN ---
	//kiểm tra cả cờ CARRY
	if ((pkt2cmp.aluout === aluout_chk) && (pkt2cmp.carry === carry_chk)) begin
		pass_count++;
		$display($time, "ns: [TC2 - SHIFT] [PASS] | OP: %0d | In1: %h, Shift: %0d -> OUT: %h, CARRY: %b", 
				operation_chk, aluin1_chk, shift_number_chk, pkt2cmp.aluout, pkt2cmp.carry);
	end 
	else begin
		fail_count++;
		$display($time, "ns: [TC2 - SHIFT] [FAIL] | OP: %0d | In1: %h, Shift: %0d", 
				operation_chk, aluin1_chk, shift_number_chk);
		$display("          => EXPECTED: OUT = %h, CARRY = %b", aluout_chk, carry_chk);
		$display("          => ACTUAL  : OUT = %h, CARRY = %b", pkt2cmp.aluout, pkt2cmp.carry);
	end
endtask

task Scoreboard::check_mem();

	// MEM_WRITE

	if (opselect_chk == `MEM_WRITE) begin
		if (pkt_sent.immp_regn_op_gen == 1'b1) begin
			mem_en_chk = 1'b1;
			memout_chk = pkt_sent.src2;
		end else begin
			mem_en_chk = 1'b0;
			memout_chk = 0;
		end
		
		// ALU hoàn toàn bị ngắt ở lệnh Ghi
		aluout_chk = 0; 
		carry_chk = 0;
		
		// KIỂM TRA LỆNH GHI (So sánh tín hiệu mem_write_en và mem_data_write_out)
		if ((pkt2cmp.mem_write_en === mem_en_chk) && (pkt2cmp.mem_data_write_out === memout_chk)) begin
			pass_count++;
			$display($time, "ns: [TC3 - WRITE] [PASS] | Write_EN: %b, Data_Out: %h", 
					pkt2cmp.mem_write_en, pkt2cmp.mem_data_write_out);
		end else begin
			fail_count++;
			$display($time, "ns: [TC3 - WRITE] [FAIL]");
			$display("          => EXPECTED: Write_EN = %b, Data_Out = %h", mem_en_chk, memout_chk);
			$display("          => ACTUAL  : Write_EN = %b, Data_Out = %h", pkt2cmp.mem_write_en, pkt2cmp.mem_data_write_out);
		end
	end
	
	
	// MEM_READ
	
	else if (opselect_chk == `MEM_READ) begin
		mem_en_chk = 1'b0; // Không ghi
		carry_chk  = 1'b0; // Spec: Lệnh Đọc luôn có carry = 0
		
		case(operation_chk)
			// 000: LOADBYTE (Kéo dài bit dấu của 8-bit cuối)
			`LOADBYTE:  aluout_chk = {{24{aluin2_chk[7]}}, aluin2_chk[7:0]};
			
			// 100: LOADBYTEU (Chèn 24 số 0 vào phía trước)
			`LOADBYTEU: aluout_chk = {24'b0, aluin2_chk[7:0]};
			
			// 001: LOADHALF (Kéo dài bit dấu của 16-bit cuối)
			`LOADHALF:  aluout_chk = {{16{aluin2_chk[15]}}, aluin2_chk[15:0]};
			
			// 101: LOADHALFU (Chèn 16 số 0 vào phía trước)
			`LOADHALFU: aluout_chk = {16'b0, aluin2_chk[15:0]};
			
			// 011: LOADWORD (Lấy nguyên 32-bit)
			`LOADWORD:  aluout_chk = aluin2_chk;
			
			// Các mã OP không hợp lệ khác -> Lấy nguyên aluin2
			default:    aluout_chk = aluin2_chk; 
		endcase
		
		// KIỂM TRA LỆNH ĐỌC (So sánh ngõ ra ALU và Cờ Carry)
		if ((pkt2cmp.aluout === aluout_chk) && (pkt2cmp.carry === carry_chk)) begin
			pass_count++;
			$display($time, "ns: [TC3 - READ ] [PASS] | OP: %0b | Data_In: %h -> ALU_OUT: %h", 
					operation_chk, aluin2_chk, pkt2cmp.aluout);
		end else begin
			fail_count++;
			$display($time, "ns: [TC3 - READ ] [FAIL] | OP: %0b | Data_In: %h", operation_chk, aluin2_chk);
			$display("          => EXPECTED: ALU_OUT = %h, CARRY = %b", aluout_chk, carry_chk);
			$display("          => ACTUAL  : ALU_OUT = %h, CARRY = %b", pkt2cmp.aluout, pkt2cmp.carry);
		end
	end
endtask

function void Scoreboard::report();
	$display("\n==================================================");
	//$display("        TESTCASE 1 (ARITH_LOGIC) FINAL REPORT     ");
	//$display("        TESTCASE 2 (SHIFT_REG) FINAL REPORT       ");
	//$display("        TESTCASE 3 (MEMORY_RW) FINAL REPORT       ");
	$display("                    FINAL REPORT                  ");
	$display("==================================================");
	$display(" Total Packets Checked : %0d", pass_count + fail_count);
	$display(" Total PASS            : %0d", pass_count);
	$display(" Total FAIL            : %0d", fail_count);
	$display("==================================================");
endfunction