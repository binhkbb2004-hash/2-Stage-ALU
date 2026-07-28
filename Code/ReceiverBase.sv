
class ReceiverBase;
	virtual Execute_io.TB Execute;	// interface signals
	virtual DUT_probe_if Prober; // Probe signals
	
	string   name;		// unique identifier
	OutputPacket   pkt2cmp;		// actual Packet object
	reg	[`REGISTER_WIDTH-1:0]	aluout2cmp;
	reg				mem_en2cmp;
	reg	[`REGISTER_WIDTH-1:0]	memout2cmp;
	reg				carry2cmp;
	reg 			      prev_mem_en = 0;
	reg [`REGISTER_WIDTH-1:0] prev_memout = 0;

	// Connections for the Probe signals
	reg 	[`REGISTER_WIDTH-1:0]	aluin1_cmp;
	reg 	[`REGISTER_WIDTH-1:0]	aluin2_cmp; 
	reg 	[2:0]			opselect_cmp;
	reg 	[2:0]			operation_cmp;
	reg 	[4:0]  			shift_number_cmp;
	reg 				enable_shift_cmp; 
	reg 				enable_arith_cmp; 
	
	extern function new(string name = "ReceiverBase", virtual Execute_io.TB Execute, virtual DUT_probe_if Prober);
	extern virtual task recv();
	extern virtual task get_payload();
endclass

function ReceiverBase::new(string name, virtual Execute_io.TB Execute, virtual DUT_probe_if Prober);
	this.name = name;
	this.Execute = Execute;
	this.Prober = Prober;
	pkt2cmp = new();
endfunction

task ReceiverBase::recv();
	int pkt_cnt = 0;
	get_payload();
	pkt2cmp.name = $psprintf("rcvdPkt[%0d]", pkt_cnt++);
	pkt2cmp.aluout = aluout2cmp;
	pkt2cmp.mem_write_en = mem_en2cmp;
	pkt2cmp.mem_data_write_out = memout2cmp;
	pkt2cmp.carry			= carry2cmp;
	
	// Probe the internal signals as well.	
	pkt2cmp.aluin1 = aluin1_cmp; 
	pkt2cmp.aluin2 = aluin2_cmp; 
	pkt2cmp.opselect = opselect_cmp;
	pkt2cmp.operation = operation_cmp;	
	pkt2cmp.shift_number = shift_number_cmp;
	pkt2cmp.enable_shift = enable_shift_cmp; 
	pkt2cmp.enable_arith = enable_arith_cmp;		
endtask

task ReceiverBase::get_payload();
	mem_en2cmp = prev_mem_en;
	memout2cmp = prev_memout;

	prev_mem_en = Execute.cb.mem_write_en;
	prev_memout = Execute.cb.mem_data_write_out;

	aluin1_cmp = Prober.aluin1; 
	aluin2_cmp = Prober.aluin2; 
	opselect_cmp = Prober.opselect;
	operation_cmp = Prober.operation;	
	shift_number_cmp = Prober.shift_number;
	enable_shift_cmp = Prober.enable_shift; 
	enable_arith_cmp = Prober.enable_arith;

	@ (Execute.cb);
	aluout2cmp = Execute.cb.aluout;
	carry2cmp = Execute.cb.carry;		
endtask