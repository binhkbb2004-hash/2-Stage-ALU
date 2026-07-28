
class Receiver extends ReceiverBase;
//  mailbox out_box;	// Scoreboard mailbox
  	typedef mailbox #(OutputPacket) rx_box_type;
  	rx_box_type 	rx_out_box;		// mailbox for Packet objects To Scoreboard 
	//int 			numpackets;
   	extern function new(string name = "Receiver", rx_box_type rx_out_box, virtual Execute_io.TB Execute, virtual DUT_probe_if Prober);
   	extern virtual task start();
endclass

function Receiver::new(string name, rx_box_type rx_out_box, virtual Execute_io.TB Execute, virtual DUT_probe_if Prober);
  super.new(name, Execute, Prober);
  //if (TRACE_ON) $display("[TRACE]%0d %s:%m", $time, name);
  this.rx_out_box = rx_out_box;
  //this.numpackets = numpackets;
endfunction

task Receiver::start();
    repeat(2) @(Execute.cb); // Code gốc chỉ chạy 1 @(.cb) nên bị lệch timing, nâng lên thành 2
    
    fork
        forever
        begin
            recv(); 
            begin
                OutputPacket pkt = new pkt2cmp; 
                rx_out_box.put(pkt); 
            end
        end 
    join_none
endtask