library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ov5640_capture is
    port (
        -- Clock and reset
        pclk  : in  std_logic;
        rst_n : in  std_logic;

        -- Camera DVP interface
        vsync : in  std_logic;
        href  : in  std_logic;
        d     : in  std_logic_vector(7 downto 0);

        -- Pixel output interface
        addr  : out std_logic_vector(18 downto 0);
        dout  : out std_logic_vector(15 downto 0);
        we    : out std_logic
    );
end ov5640_capture;


architecture behavioral of ov5640_capture is

    constant FRAME_WIDTH  : natural := 640;
    constant FRAME_HEIGHT : natural := 480;
    constant FRAME_SIZE   : natural :=
        FRAME_WIDTH * FRAME_HEIGHT;

    signal byte_high : std_logic_vector(7 downto 0);
    signal byte_sel  : std_logic;

    signal pixel_cnt : integer range 0 to FRAME_SIZE;

begin

    process(pclk)
    begin
        if rising_edge(pclk) then

            if rst_n = '0' then

                byte_high <= (others => '0');
                byte_sel  <= '0';
                pixel_cnt <= 0;

                addr <= (others => '0');
                dout <= (others => '0');
                we   <= '0';

            else

                -- Default: no valid pixel
                we <= '0';

                -- Frame synchronization
                if vsync = '1' then

                    pixel_cnt <= 0;
                    byte_sel  <= '0';

                -- Line synchronization
                elsif href = '0' then

                    byte_sel <= '0';

                -- Active pixel data
                else

                    if byte_sel = '0' then

                        -- Receive the high byte
                        byte_high <= d;
                        byte_sel  <= '1';

                    else

                        -- Assemble a complete RGB565 pixel
                        byte_sel <= '0';

                        if pixel_cnt < FRAME_SIZE then

                            dout <= byte_high & d;

                            addr <= std_logic_vector(
                                to_unsigned(pixel_cnt, 19)
                            );

                            we <= '1';

                            pixel_cnt <= pixel_cnt + 1;

                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;

end behavioral;
