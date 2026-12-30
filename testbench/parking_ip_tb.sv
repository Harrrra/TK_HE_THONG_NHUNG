`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2026 05:51:26 PM
// Design Name: 
// Module Name: parking_ip_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
import axi_vip_pkg::*;
import design_2_axi_vip_0_0_pkg::*;

module parking_ip_tb;

  // địa chỉ gốc của parking_ip_0 (lấy từ Address Editor)
  localparam [31:0] BASE = 32'h44A00000;

  // Số chu kỳ debounce dùng khi mô phỏng (ghi vào thanh ghi DEBOUNCE).
  // 20 chu kỳ @100 MHz = 200 ns. Giữ nút 1000 ns là đủ dư.
  localparam integer SIM_DEBOUNCE = 20;
  localparam integer HOLD_NS      = 1000;

  localparam [31:0] REG_CTRL     = 32'h00;
  localparam [31:0] REG_CAPACITY = 32'h04;
  localparam [31:0] REG_COUNT    = 32'h08;
  localparam [31:0] REG_STATUS   = 32'h0C;
  localparam [31:0] REG_DEBOUNCE = 32'h10;

  logic sys_clock = 0;
  logic reset = 0;            // nút reset của board, tích cực mức thấp
  logic btn_in_0 = 0;
  logic btn_out_0 = 0;
  wire        full_0, empty_0;
  wire [3:0]  count_0;

  always #5 sys_clock = ~sys_clock;   // 100 MHz

  design_2_wrapper uut (
    .sys_clock(sys_clock),
    .reset(reset),
    .btn_in_0(btn_in_0),
    .btn_out_0(btn_out_0),
    .full_0(full_0),
    .empty_0(empty_0),
    .count_0(count_0)
  );

  design_2_axi_vip_0_0_mst_t agent;

  task automatic axi_wr(input [31:0] offset, input [31:0] data);
    xil_axi_resp_t resp;
    agent.AXI4LITE_WRITE_BURST(BASE + offset, 0, data, resp);
  endtask

  task automatic axi_rd(input [31:0] offset, output [31:0] data);
    xil_axi_data_beat beat;
    xil_axi_resp_t    resp;
    agent.AXI4LITE_READ_BURST(BASE + offset, 0, beat, resp);
    data = beat[31:0];
  endtask

  task automatic check(input string name, input [31:0] got, input [31:0] expected);
    if (got === expected)
      $display("[%0t] PASS  %-28s = %0d", $time, name, got);
    else
      $display("[%0t] FAIL  %-28s : doc duoc %0d, mong doi %0d", $time, name, got, expected);
  endtask

  // bấm nút có nhiễu (bounce) ngắn rồi giữ ổn định, sau đó nhả và chờ ổn định
  task automatic press_in;
    begin
      btn_in_0 = 1; #50; btn_in_0 = 0; #50; btn_in_0 = 1; #50; btn_in_0 = 0; #30;
      btn_in_0 = 1; #(HOLD_NS);
      btn_in_0 = 0; #(HOLD_NS);
    end
  endtask

  task automatic press_out;
    begin
      btn_out_0 = 1; #50; btn_out_0 = 0; #50; btn_out_0 = 1; #50; btn_out_0 = 0; #30;
      btn_out_0 = 1; #(HOLD_NS);
      btn_out_0 = 0; #(HOLD_NS);
    end
  endtask

  logic [31:0] v;

  initial begin
    agent = new("master vip agent", uut.design_2_i.axi_vip_0.inst.IF);

    // giữ reset, nhả reset rồi chờ MMCM lock và Processor System Reset nhả
    reset = 0;
    #200;
    reset = 1;
    #100_000;                   // 100 us

    agent.start_master();
    #100;

    // 0. DEBOUNCE: mặc định 20 ms (2_000_000 chu kỳ), sau đó đổi nhỏ cho mô phỏng
    axi_rd(REG_DEBOUNCE, v);  check("DEBOUNCE mac dinh", v, 2000000);
    axi_wr(REG_DEBOUNCE, SIM_DEBOUNCE);
    axi_rd(REG_DEBOUNCE, v);  check("DEBOUNCE sau khi ghi", v, SIM_DEBOUNCE);

    // 1. CAPACITY mặc định và ghi/đọc
    axi_rd(REG_CAPACITY, v);  check("CAPACITY mac dinh", v, 8);
    axi_wr(REG_CAPACITY, 2);
    axi_rd(REG_CAPACITY, v);  check("CAPACITY sau khi ghi 2", v, 2);

    // 2. clear và trạng thái ban đầu
    axi_wr(REG_CTRL, 1);
    #100;
    axi_rd(REG_COUNT, v);     check("COUNT sau clear", v, 0);
    axi_rd(REG_STATUS, v);    check("STATUS (empty = bit1)", v & 32'h3, 2);
    check("chan empty", empty_0, 1);

    // 3. 2 xe vào -> đầy
    press_in; press_in;
    axi_rd(REG_COUNT, v);     check("COUNT sau 2 xe vao", v, 2);
    axi_rd(REG_STATUS, v);    check("STATUS (full = bit0)", v & 32'h3, 1);
    check("chan full", full_0, 1);
    check("count_0 ngo ra", count_0, 2);

    // 4. xe thứ 3 bị chặn
    press_in;
    axi_rd(REG_COUNT, v);     check("COUNT khi day (bi chan)", v, 2);
    axi_rd(REG_STATUS, v);    check("bao day (bit2)", v, 5);    // 0101

    // 5. xe ra
    press_out;
    axi_rd(REG_COUNT, v);     check("COUNT sau 1 xe ra", v, 1);
    axi_rd(REG_STATUS, v);    check("STATUS (con cho)", v & 32'h3, 0);

    press_out;
    axi_rd(REG_COUNT, v);     check("COUNT sau khi ra het", v, 0);
    axi_rd(REG_STATUS, v);    check("STATUS (empty = bit1)", v & 32'h3, 2);

    // 6. xe ra khi bãi rỗng: không được âm
    press_out;
    axi_rd(REG_COUNT, v);     check("COUNT khi rong (khong am)", v, 0);
    axi_rd(REG_STATUS, v);    check("bao rong (bit3)", v, 14);  // 1110

    // 7. ghi vào thanh ghi chỉ đọc bị bỏ qua
    axi_wr(REG_COUNT, 5);
    axi_rd(REG_COUNT, v);     check("COUNT khi ghi vao reg RO", v, 0);

    $display("=== KET THUC MO PHONG ===");
    $finish;
  end

endmodule
