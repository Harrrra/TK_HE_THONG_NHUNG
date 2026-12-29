----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/18/2026 04:49:34 PM
-- Design Name: 
-- Module Name: debounce - Behavioral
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

entity debounce is
    generic (
        DEBOUNCE_CYCLES : integer := 2_000_000
    );
    port (
        clk       : in  std_logic;
        rstn      : in  std_logic;
        btn_raw   : in  std_logic;
        btn_pulse : out std_logic
    );
end debounce;

architecture rtl of debounce is
    signal sync0, sync1 : std_logic := '0';
    signal stable       : std_logic := '0';
    signal stable_prev  : std_logic := '0';
    signal cnt          : integer range 0 to DEBOUNCE_CYCLES := 0;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rstn = '0' then
                sync0       <= '0';
                sync1       <= '0';
                stable      <= '0';
                stable_prev <= '0';
                cnt         <= 0;
            else
                -- đồng bộ hoá
                sync0 <= btn_raw;
                sync1 <= sync0;

                -- lọc nhiễu
                if sync1 /= stable then
                    if cnt = DEBOUNCE_CYCLES - 1 then
                        stable <= sync1;
                        cnt    <= 0;
                    else
                        cnt <= cnt + 1;
                    end if;
                else
                    cnt <= 0;
                end if;

                -- bắt cạnh lên
                stable_prev <= stable;
            end if;
        end if;
    end process;

    btn_pulse <= stable and (not stable_prev);
end rtl;