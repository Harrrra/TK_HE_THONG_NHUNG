library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity parking_core is
    port (
        clk             : in  std_logic;
        rstn            : in  std_logic;                      -- active low
        clear           : in  std_logic;                      -- từ CTRL bit0
        capacity        : in  std_logic_vector(3 downto 0);   -- từ thanh ghi CAPACITY
        debounce_cycles : in  unsigned(31 downto 0);          -- từ thanh ghi DEBOUNCE
        btn_in          : in  std_logic;
        btn_out         : in  std_logic;
        count           : out std_logic_vector(3 downto 0);
        full            : out std_logic;
        empty           : out std_logic;
        in_blocked      : out std_logic;   -- đã có xe vào khi bãi đầy (STATUS bit2)
        out_blocked     : out std_logic    -- đã có xe ra khi bãi rỗng (STATUS bit3)
    );
end parking_core;

architecture Behavioral of parking_core is
    type state_t is (S_EMPTY, S_AVAILABLE, S_FULL);
    signal state : state_t := S_EMPTY;
    signal cnt   : unsigned(3 downto 0) := (others => '0');
    signal cap   : unsigned(3 downto 0);
    signal in_p  : std_logic;
    signal out_p : std_logic;
    signal in_blk_r  : std_logic := '0';
    signal out_blk_r : std_logic := '0';
begin
    cap <= unsigned(capacity);

    u_deb_in : entity work.debounce
        port map (clk => clk, rstn => rstn, debounce_cycles => debounce_cycles,
                  btn_raw => btn_in, btn_pulse => in_p);

    u_deb_out : entity work.debounce
        port map (clk => clk, rstn => rstn, debounce_cycles => debounce_cycles,
                  btn_raw => btn_out, btn_pulse => out_p);

    process (clk)
    begin
        if rising_edge(clk) then
            if rstn = '0' or clear = '1' then
                cnt       <= (others => '0');
                state     <= S_EMPTY;
                in_blk_r  <= '0';
                out_blk_r <= '0';
            else
                if in_p = '1' and out_p = '0' then
                    if cnt < cap then
                        cnt <= cnt + 1;          -- xe vào hợp lệ
                    else
                        in_blk_r <= '1';         -- xe vào khi đầy: bị chặn, bật cờ
                    end if;
                elsif out_p = '1' and in_p = '0' then
                    if cnt > 0 then
                        cnt <= cnt - 1;          -- xe ra hợp lệ
                    else
                        out_blk_r <= '1';        -- xe ra khi rỗng: bật cờ
                    end if;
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

    count       <= std_logic_vector(cnt);
    full        <= '1' when state = S_FULL  else '0';
    empty       <= '1' when state = S_EMPTY else '0';
    in_blocked  <= in_blk_r;
    out_blocked <= out_blk_r;
end Behavioral;