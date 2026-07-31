
class Receiver extends ReceiverBase;
//  mailbox out_box  Scoreboard mailbox
  	typedef mailbox #(OutputPacket) rx_box_type;
  	rx_box_type 	rx_out_box;		// mailbox for Packet to Scoreboard 
   	extern function new(string name = "Receiver", rx_box_type rx_out_box, virtual Execute_io.TB Execute, virtual DUT_probe_if Prober);
   	extern virtual task start();
endclass

function Receiver::new(string name, rx_box_type rx_out_box, virtual Execute_io.TB Execute, virtual DUT_probe_if Prober);
  super.new(name, Execute, Prober);
  this.rx_out_box = rx_out_box;
endfunction

task Receiver::start();
    repeat(2) @(Execute.cb); 
    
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