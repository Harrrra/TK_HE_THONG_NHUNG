library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity parking_ip_slave_lite_v1_0_S_AXI is
	generic (
		-- Users to add parameters here
		-- Gia tri mac dinh cua thanh ghi DEBOUNCE sau reset (so chu ky clock)
		C_DEBOUNCE_CYCLES	: integer	:= 2000000;
		-- User parameters ends
		-- Do not modify the parameters beyond this line

		-- Width of S_AXI data bus
		C_S_AXI_DATA_WIDTH	: integer	:= 32;
		-- Width of S_AXI address bus
		C_S_AXI_ADDR_WIDTH	: integer	:= 5
	);
	port (
		-- Users to add ports here
		btn_in		: in  std_logic;
		btn_out		: in  std_logic;
		full		: out std_logic;
		empty		: out std_logic;
		count		: out std_logic_vector(3 downto 0);
		-- User ports ends
		-- Do not modify the ports beyond this line

		-- Global Clock Signal
		S_AXI_ACLK	: in std_logic;
		-- Global Reset Signal. This Signal is Active LOW
		S_AXI_ARESETN	: in std_logic;
		-- Write address (issued by master, acceped by Slave)
		S_AXI_AWADDR	: in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
		-- Write channel Protection type
		S_AXI_AWPROT	: in std_logic_vector(2 downto 0);
		-- Write address valid
		S_AXI_AWVALID	: in std_logic;
		-- Write address ready
		S_AXI_AWREADY	: out std_logic;
		-- Write data (issued by master, acceped by Slave)
		S_AXI_WDATA	: in std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
		-- Write strobes
		S_AXI_WSTRB	: in std_logic_vector((C_S_AXI_DATA_WIDTH/8)-1 downto 0);
		-- Write valid
		S_AXI_WVALID	: in std_logic;
		-- Write ready
		S_AXI_WREADY	: out std_logic;
		-- Write response
		S_AXI_BRESP	: out std_logic_vector(1 downto 0);
		-- Write response valid
		S_AXI_BVALID	: out std_logic;
		-- Response ready
		S_AXI_BREADY	: in std_logic;
		-- Read address (issued by master, acceped by Slave)
		S_AXI_ARADDR	: in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
		-- Protection type
		S_AXI_ARPROT	: in std_logic_vector(2 downto 0);
		-- Read address valid
		S_AXI_ARVALID	: in std_logic;
		-- Read address ready
		S_AXI_ARREADY	: out std_logic;
		-- Read data (issued by slave)
		S_AXI_RDATA	: out std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
		-- Read response
		S_AXI_RRESP	: out std_logic_vector(1 downto 0);
		-- Read valid
		S_AXI_RVALID	: out std_logic;
		-- Read ready
		S_AXI_RREADY	: in std_logic
	);
end parking_ip_slave_lite_v1_0_S_AXI;

architecture arch_imp of parking_ip_slave_lite_v1_0_S_AXI is

	-- AXI4LITE signals
	signal axi_awaddr	: std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
	signal axi_awready	: std_logic;
	signal axi_wready	: std_logic;
	signal axi_bresp	: std_logic_vector(1 downto 0);
	signal axi_bvalid	: std_logic;
	signal axi_araddr	: std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
	signal axi_arready	: std_logic;
	signal axi_rresp	: std_logic_vector(1 downto 0);
	signal axi_rvalid	: std_logic;

	constant ADDR_LSB  : integer := (C_S_AXI_DATA_WIDTH/32)+ 1;
	-- 3 bit dia chi thanh ghi (bit [4:2]) -> toi da 8 thanh ghi
	constant OPT_MEM_ADDR_BITS : integer := 2;

	-- Thanh ghi ghi được:
	--   0x00 CTRL     : bit0 = clear (tự xoá sau 1 chu kỳ, xoá luôn các cờ bit2, bit3 của STATUS)
	--   0x04 CAPACITY : sức chứa tối đa (4 bit thấp)
	--   0x10 DEBOUNCE : số chu kỳ clock cần ổn định (mặc định C_DEBOUNCE_CYCLES)
	signal slv_reg0	:std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal slv_reg1	:std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal slv_reg4	:std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);

	-- Thanh ghi chỉ đọc (lấy từ parking_core):
	--   0x08 COUNT    : số xe đang đỗ
	--   0x0C STATUS   : bit0 = full, bit1 = empty,
	--                   bit2 = có xe vào khi đầy (giữ tới clear),
	--                   bit3 = có xe ra khi rỗng (giữ tới clear)
	signal reg_count	:std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal reg_status	:std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);

	signal core_count	: std_logic_vector(3 downto 0);
	signal core_full	: std_logic;
	signal core_empty	: std_logic;
	signal core_in_blk	: std_logic;
	signal core_out_blk	: std_logic;

	signal byte_index	: integer;

	signal mem_logic  : std_logic_vector(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB);

	--State machine local parameters
	constant Idle : std_logic_vector(1 downto 0) := "00";
	constant Raddr: std_logic_vector(1 downto 0) := "10";
	constant Rdata: std_logic_vector(1 downto 0) := "11";
	constant Waddr: std_logic_vector(1 downto 0) := "10";
	constant Wdata: std_logic_vector(1 downto 0) := "11";
	--State machine variables
	signal state_read : std_logic_vector(1 downto 0);
	signal state_write: std_logic_vector(1 downto 0);
begin
	-- I/O Connections assignments

	S_AXI_AWREADY	<= axi_awready;
	S_AXI_WREADY	<= axi_wready;
	S_AXI_BRESP	<= axi_bresp;
	S_AXI_BVALID	<= axi_bvalid;
	S_AXI_ARREADY	<= axi_arready;
	S_AXI_RRESP	<= axi_rresp;
	S_AXI_RVALID	<= axi_rvalid;
	mem_logic	<= S_AXI_AWADDR(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB) when (S_AXI_AWVALID = '1') else axi_awaddr(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB);

	-- Implement Write state machine
	process (S_AXI_ACLK)
	begin
	  if rising_edge(S_AXI_ACLK) then
	    if S_AXI_ARESETN = '0' then
	      axi_awready <= '0';
	      axi_wready <= '0';
	      axi_bvalid <= '0';
	      axi_bresp <= (others => '0');
	      state_write <= Idle;
	    else
	      case (state_write) is
	        when Idle =>
	          if (S_AXI_ARESETN = '1') then
	            axi_awready <= '1';
	            axi_wready <= '1';
	            state_write <= Waddr;
	          else
	            state_write <= state_write;
	          end if;
	        when Waddr =>
	          if (S_AXI_AWVALID = '1' and axi_awready = '1') then
	            axi_awaddr <= S_AXI_AWADDR;
	            if (S_AXI_WVALID = '1') then
	              axi_awready <= '1';
	              state_write <= Waddr;
	              axi_bvalid <= '1';
	            else
	              axi_awready <= '0';
	              state_write <= Wdata;
	              if (S_AXI_BREADY = '1' and axi_bvalid = '1') then
	                axi_bvalid <= '0';
	              end if;
	            end if;
	          else
	            state_write <= state_write;
	            if (S_AXI_BREADY = '1' and axi_bvalid = '1') then
	              axi_bvalid <= '0';
	            end if;
	          end if;
	        when Wdata =>
	          if (S_AXI_WVALID = '1') then
	            state_write <= Waddr;
	            axi_bvalid <= '1';
	            axi_awready <= '1';
	          else
	            state_write <= state_write;
	            if (S_AXI_BREADY ='1' and axi_bvalid = '1') then
	              axi_bvalid <= '0';
	            end if;
	          end if;
	        when others =>
	          axi_awready <= '0';
	          axi_wready <= '0';
	          axi_bvalid <= '0';
	      end case;
	    end if;
	  end if;
	end process;

	-- Register write logic
	-- CTRL (reg0), CAPACITY (reg1), DEBOUNCE (reg4) ghi được.
	-- Ghi vào 0x08, 0x0C (COUNT, STATUS) bị bỏ qua.
	process (S_AXI_ACLK)
	begin
	  if rising_edge(S_AXI_ACLK) then
	    if S_AXI_ARESETN = '0' then
	      slv_reg0 <= (others => '0');
	      slv_reg1 <= std_logic_vector(to_unsigned(8, C_S_AXI_DATA_WIDTH)); -- sức chứa mặc định = 8
	      slv_reg4 <= std_logic_vector(to_unsigned(C_DEBOUNCE_CYCLES, C_S_AXI_DATA_WIDTH));
	    else
	      -- CTRL tự xoá: bit clear chỉ tồn tại 1 chu kỳ
	      slv_reg0 <= (others => '0');

	      if (S_AXI_WVALID = '1') then
	        case (mem_logic) is
	          when b"000" =>
	            for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
	              if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                slv_reg0(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	              end if;
	            end loop;
	          when b"001" =>
	            for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
	              if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                slv_reg1(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	              end if;
	            end loop;
	          when b"100" =>
	            for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
	              if ( S_AXI_WSTRB(byte_index) = '1' ) then
	                slv_reg4(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
	              end if;
	            end loop;
	          when others =>
	            null; -- COUNT, STATUS chỉ đọc
	        end case;
	      end if;
	    end if;
	  end if;
	end process;

	-- Implement read state machine
	process (S_AXI_ACLK)
	begin
	  if rising_edge(S_AXI_ACLK) then
	    if S_AXI_ARESETN = '0' then
	      axi_arready <= '0';
	      axi_rvalid <= '0';
	      axi_rresp <= (others => '0');
	      state_read <= Idle;
	    else
	      case (state_read) is
	        when Idle =>
	          if (S_AXI_ARESETN = '1') then
	            axi_arready <= '1';
	            state_read <= Raddr;
	          else
	            state_read <= state_read;
	          end if;
	        when Raddr =>
	          if (S_AXI_ARVALID = '1' and axi_arready = '1') then
	            state_read <= Rdata;
	            axi_rvalid <= '1';
	            axi_arready <= '0';
	            axi_araddr <= S_AXI_ARADDR;
	          else
	            state_read <= state_read;
	          end if;
	        when Rdata =>
	          if (axi_rvalid = '1' and S_AXI_RREADY = '1') then
	            axi_rvalid <= '0';
	            axi_arready <= '1';
	            state_read <= Raddr;
	          else
	            state_read <= state_read;
	          end if;
	        when others =>
	          axi_arready <= '0';
	          axi_rvalid <= '0';
	      end case;
	    end if;
	  end if;
	end process;

	-- Register read mux
	S_AXI_RDATA <= slv_reg0   when (axi_araddr(ADDR_LSB+OPT_MEM_ADDR_BITS downto ADDR_LSB) = "000" ) else
	               slv_reg1   when (axi_araddr(ADDR_LSB+OPT_MEM_ADDR_BITS downto ADDR_LSB) = "001" ) else
	               reg_count  when (axi_araddr(ADDR_LSB+OPT_MEM_ADDR_BITS downto ADDR_LSB) = "010" ) else
	               reg_status when (axi_araddr(ADDR_LSB+OPT_MEM_ADDR_BITS downto ADDR_LSB) = "011" ) else
	               slv_reg4   when (axi_araddr(ADDR_LSB+OPT_MEM_ADDR_BITS downto ADDR_LSB) = "100" ) else
	               (others => '0');

	-- Add user logic here

	-- Đưa COUNT và STATUS vào thanh ghi đọc
	reg_count <= std_logic_vector(resize(unsigned(core_count), C_S_AXI_DATA_WIDTH));

	process (core_full, core_empty, core_in_blk, core_out_blk)
	begin
	  reg_status <= (others => '0');
	  reg_status(0) <= core_full;
	  reg_status(1) <= core_empty;
	  reg_status(2) <= core_in_blk;
	  reg_status(3) <= core_out_blk;
	end process;

	-- Ngõ ra ra ngoài IP
	count <= core_count;
	full  <= core_full;
	empty <= core_empty;

	-- Lõi đếm xe (debounce + FSM)
	u_core : entity work.parking_core
		port map (
			clk             => S_AXI_ACLK,
			rstn            => S_AXI_ARESETN,
			clear           => slv_reg0(0),
			capacity        => slv_reg1(3 downto 0),
			debounce_cycles => unsigned(slv_reg4),
			btn_in          => btn_in,
			btn_out         => btn_out,
			count           => core_count,
			full            => core_full,
			empty           => core_empty,
			in_blocked      => core_in_blk,
			out_blocked     => core_out_blk
		);

	-- User logic ends

end arch_imp;