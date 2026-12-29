library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity debounce is
    port (
        clk       : in  std_logic;
        rstn      : in  std_logic;
        cycles    : in  unsigned(31 downto 0);  -- số chu kỳ clock cần ổn định
        btn_raw   : in  std_logic;
        btn_pulse : out std_logic
    );
end debounce;

architecture rtl of debounce is
    signal sync0, sync1 : std_logic := '0';
    signal stable       : std_logic := '0';
    signal stable_prev  : std_logic := '0';
    signal cnt          : unsigned(31 downto 0) := (others => '0');
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rstn = '0' then
                sync0       <= '0';
                sync1       <= '0';
                stable      <= '0';
                stable_prev <= '0';
                cnt         <= (others => '0');
            else
                -- đồng bộ hoá
                sync0 <= btn_raw;
                sync1 <= sync0;

                -- lọc nhiễu
                if sync1 /= stable then
                    if (cnt + 1) >= cycles then   -- an toàn cả khi cycles = 0 hoặc 1
                        stable <= sync1;
                        cnt    <= (others => '0');
                    else
                        cnt <= cnt + 1;
                    end if;
                else
                    cnt <= (others => '0');
                end if;

                -- bắt cạnh lên
                stable_prev <= stable;
            end if;
        end if;
    end process;

    btn_pulse <= stable and (not stable_prev);
end rtl;