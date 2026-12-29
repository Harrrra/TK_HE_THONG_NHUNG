----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/18/2026 04:48:02 PM
-- Design Name: 
-- Module Name: parking_core - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity parking_core is
    generic (
        DEBOUNCE_CYCLES : integer := 2_000_000   -- 20 ms @ 100 MHz
    );
    port (
        clk      : in  std_logic;
        rstn     : in  std_logic;                      -- active low
        clear    : in  std_logic;                      -- từ CTRL bit0
        capacity : in  std_logic_vector(3 downto 0);   -- từ thanh ghi CAPACITY
        btn_in   : in  std_logic;
        btn_out  : in  std_logic;
        count    : out std_logic_vector(3 downto 0);
        full     : out std_logic;
        empty    : out std_logic
    );
end parking_core;

architecture Behavioral of parking_core is
    type state_t is (S_EMPTY, S_AVAILABLE, S_FULL);
    signal state : state_t := S_EMPTY;
    signal cnt   : unsigned(3 downto 0) := (others => '0');
    signal cap   : unsigned(3 downto 0);
    signal in_p  : std_logic;
    signal out_p : std_logic;
begin
    cap <= unsigned(capacity);

    u_deb_in : entity work.debounce
        generic map (DEBOUNCE_CYCLES => DEBOUNCE_CYCLES)
        port map (clk => clk, rstn => rstn, btn_raw => btn_in, btn_pulse => in_p);

    u_deb_out : entity work.debounce
        generic map (DEBOUNCE_CYCLES => DEBOUNCE_CYCLES)
        port map (clk => clk, rstn => rstn, btn_raw => btn_out, btn_pulse => out_p);

    process (clk)
    begin
        if rising_edge(clk) then
            if rstn = '0' or clear = '1' then
                cnt   <= (others => '0');
                state <= S_EMPTY;
            else
                -- xe vào: chỉ khi chưa đầy; xe ra: chỉ khi chưa rỗng
                if in_p = '1' and out_p = '0' and cnt < cap then
                    cnt <= cnt + 1;
                elsif out_p = '1' and in_p = '0' and cnt > 0 then
                    cnt <= cnt - 1;
                end if;

                -- trạng thái theo cnt hiện tại
                if cnt = 0 then
                    state <= S_EMPTY;
                elsif cnt >= cap then
                    state <= S_FULL;
                else
                    state <= S_AVAILABLE;
                end if;
            end if;
        end if;
    end process;

    count <= std_logic_vector(cnt);
    full  <= '1' when state = S_FULL  else '0';
    empty <= '1' when state = S_EMPTY else '0';
end Behavioral;
