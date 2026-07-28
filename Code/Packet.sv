
class Packet;

	rand	reg	[32-1:0] 	src1;		 
	rand	reg	[32-1:0] 	src2;		 
	rand	reg	[32-1:0] 	imm;		
	rand	reg	[32-1:0] 	mem_data;		
	rand	reg				immp_regn_op_gen;
	rand	reg 	[2:0]			operation_gen;
	rand	reg 	[2:0]			opselect_gen;
	
	reg					enable;
	string 	name;
	
	constraint Limit {
		src1 inside	{[0:65534]};
		src2 inside	{[0:65534]};
		imm inside	{[0:65534]};
		mem_data inside	{[0:65534]};
		
		//opselect_gen inside {[0:1], [4:5]}; //random linh tinh 4 chế độ nhé 
		opselect_gen inside {[1:1]}; //Testcase1 ARITH_LOGIC
		//opselect_gen inside {[0:0]}; //Testcase2 SHIFT_REG
		//opselect_gen inside {[4:4]}; //Testcase3 test MEM_WRITE
		//opselect_gen inside {[5:5]}; //Testcase3 test MEM_READ


		// Các điều kiện ràng buộc
		if ((opselect_gen == `ARITH_LOGIC)){
			operation_gen inside {[0:7]};
		}
		else if ((opselect_gen == `SHIFT_REG)) {
			immp_regn_op_gen inside {0};
			operation_gen inside {[0:3]};
		}
		else if ((opselect_gen == `MEM_READ)) {
			immp_regn_op_gen inside {1};
			operation_gen inside {0, 1, 3, 4, 5};
		}
		else if ((opselect_gen == `MEM_WRITE)) {
			immp_regn_op_gen inside {1};
			operation_gen inside {[0:7]};
		}
	}
	
	extern function new(string name = "Packet");
endclass

function Packet::new(string name = "Packet");
	this.name = name;
endfunction
