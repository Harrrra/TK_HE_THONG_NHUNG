# Parking IP trên FPGA

Thiết kế IP đếm xe bãi đỗ giao tiếp AXI4-Lite, tích hợp với MicroBlaze trên kit Arty A7-35. Hai nút nhấn mô phỏng cảm biến xe vào và xe ra; IP đếm số xe, giới hạn theo sức chứa và xuất trạng thái bãi đầy/rỗng.

## Chức năng

- Đếm xe vào/ra với bộ lọc chống rung nút nhấn.
- Chặn đếm vượt sức chứa hoặc giảm xuống dưới 0.
- Cho phép phần mềm cấu hình sức chứa và thời gian chống rung qua AXI4-Lite.
- Đọc số xe và trạng thái bãi qua các thanh ghi.
- Kiểm chứng bằng testbench SystemVerilog sử dụng AXI Verification IP.

## Phần cứng và công cụ

- Kit: Digilent Arty A7-35, FPGA Artix-7.
- Xung nhịp hệ thống: 100 MHz.
- Bus: AXI4-Lite, dữ liệu 32 bit, địa chỉ 5 bit.
- Thiết kế/mô phỏng: Vivado 2025.2, XSim.
- Phần mềm nhúng: Vitis, MicroBlaze standalone.

## Bản đồ thanh ghi

| Offset | Tên | Quyền | Mô tả |
|---|---|---|---|
| `0x00` | CTRL | Ghi | Ghi bit 0 bằng 1 để xóa bộ đếm; bit tự xóa sau một chu kỳ |
| `0x04` | CAPACITY | Đọc/ghi | Sức chứa tối đa; mặc định là 8, dùng 4 bit thấp |
| `0x08` | COUNT | Chỉ đọc | Số xe hiện tại |
| `0x0C` | STATUS | Chỉ đọc | Bit 0: bãi đầy; bit 1: bãi rỗng |
| `0x10` | DEBOUNCE | Đọc/ghi | Số chu kỳ tín hiệu nút cần ổn định; mặc định 2.000.000 chu kỳ |

Sức chứa dùng 4 bit nên giá trị hợp lệ là 0–15. Với xung nhịp 100 MHz, giá trị DEBOUNCE mặc định tương ứng 20 ms.

## Cấu trúc thư mục

```text
TK_HE_THONG_NHUNG/
├── Parking_Final.xpr
├── README.md
├── .gitignore
├── constraints/
<<<<<<< HEAD
│   └── parking.xdc
=======
│   └── arty_a7_35.xdc
>>>>>>> baedb7f84f0e11a4d05c4031410bbbaaee509ae2
├── ip/
│   └── parking_ip_1_0/
├── block_design/
│   ├── system/
│   └── simulation/
├── testbench/
│   └── parking_ip_tb.sv
├── vitis/
│   ├── src/
│   └── design_1_wrapper.xsa   # tùy chọn
└── report/
    └── BaoCao_ParkingIP_LaTeX.pdf
```

## Mô phỏng

1. Mở `Parking_Final.xpr` trong Vivado.
2. Kiểm tra IP repository `ip/parking_ip_1_0` và block design mô phỏng trong `block_design/simulation/`.
3. Chọn `testbench/parking_ip_tb.sv` làm testbench rồi chạy behavioral simulation bằng XSim.

Testbench cấu hình DEBOUNCE xuống 20 chu kỳ để rút ngắn thời gian mô phỏng. Theo kết quả trong báo cáo, 18 phép kiểm tự động đều PASS.

## Triển khai MicroBlaze

1. Mở block design hệ thống trong `block_design/system/`.
<<<<<<< HEAD
2. Kiểm tra địa chỉ AXI, kết nối chân và ràng buộc board trong `constraints/parking.xdc`.
=======
2. Kiểm tra địa chỉ AXI, kết nối chân và ràng buộc board trong `constraints/arty_a7_35.xdc`.
>>>>>>> baedb7f84f0e11a4d05c4031410bbbaaee509ae2
3. Chạy synthesis, implementation và tạo bitstream trong Vivado.
4. Export hardware (XSA), sau đó tạo platform và ứng dụng standalone cho MicroBlaze trong Vitis.
5. Nạp bitstream, chạy ứng dụng và kiểm tra trạng thái qua LED/UART.

Nếu `Parking_Final.xpr` không mở được hoặc Vivado báo thiếu nguồn do đường dẫn project cũ, hãy tạo project Vivado mới cho Arty A7-35, thêm IP repository, import các block design, testbench và file XDC từ những thư mục tương ứng ở trên.

Báo cáo kèm theo mô tả kịch bản kiểm tra trên kit. Kết quả mô phỏng được trình bày riêng; chỉ bổ sung kết quả đo thực tế trên kit khi đã chạy và xác nhận.

## Tài liệu

<<<<<<< HEAD
- Báo cáo: [`report/BaoCao_ParkingIP_LaTeX.pdf`](report/BaoCao_ParkingIP_LaTeX.pdf)
=======
- Báo cáo: [`report/BaoCao_ParkingIP_LaTeX.pdf`](report/BaoCao_ParkingIP_LaTeX.pdf)
>>>>>>> baedb7f84f0e11a4d05c4031410bbbaaee509ae2
