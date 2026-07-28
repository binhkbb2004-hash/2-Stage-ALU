# 1. Xóa thư viện work cũ
if {[file exists work]} { vdel -all }
vlib work

# 2. Chỉ biên dịch Thiết kế, Giao diện và 2 file Top (Testbench đã tự động kéo vào tb.sv)
vlog Arith_ALU.vp Shift_ALU.vp Ex_Preproc.vp ALU.vp Top.v Execute.tb.sv Execute.if.sv Execute.test_top.sv

# 3. Nạp thiết kế
vsim -voptargs=+acc work.Execute_test_top

# 4. Chạy toàn bộ
run -all