// ============================================================================
// File: tq_ecc_apdu.sv
// Description: ECC APDU Test Case
// ============================================================================

`case_build_sm( tq_ecc_apdu, tgse_app_base_case )

// ============================================================================
// Task: pre_modify_sm_code
// ============================================================================
task tq_ecc_apdu::pre_modify_sm_code();
    super.pre_modify_sm_code();
endtask

// ============================================================================
// Function: user_cfg
// ============================================================================
function void tq_ecc_apdu::user_cfg();
    super.user_cfg();
    
    // ISO7816 CLK configuration
    cfg_chip.set_7816_clk(20);  // iso7816_clk_pad = 20MHz
    
    // Testcos file configuration
    cfg_chip.cos_file_name = "DMT_TQSE_TESTCOS_V1.00_20260520_forPageECC_bak.txt";
    cfg_chip.cos_file_name = "DMT_TQSE_TESTCOS_V1.01_20260509_2_bak.txt";
    
    // Force testbench settings
    force testbench.u_tb_dut.u_design.u_clk_top.u_clk_div.sys_current[2:0] = 2'h2;
    
    // ISO7816 configuration check (commented out)
    // cfg_chip.iso7816_cfg_check_en = 0;
endfunction

// ============================================================================
// Task: user_run
// ============================================================================
task tq_ecc_apdu::user_run();
    bit [31:0] addr;
    bit [31:0] ecc_code;
    bit [31:0] acc_sum;
    bit [15:0] ecc_code1;
    bit [15:0] acc_sum1;
    logic [31:0] word;
    logic [31:0] data[64];
    string wr_data_str;
    string random;
    string instruction;
    string high_1str;
    string low_255str;
    string high_5str;
    string low_251str;
    string two_char;
    
    addr = 'h1400_3000;  // RAM address
    
    random = 1;
    
    // ========================================================================
    // Random Data Generation Mode
    // ========================================================================
    if(random == 1) begin
        for(int i = 0; i < 256; i = i + 1) begin
            byte rand_byte = $random;
            wr_data_str = {wr_data_str, $sformat("%02h", rand_byte)};
        end
        $display("final wr_data_str = %s", wr_data_str);
    end
    else begin
        // Fixed data pattern (commented out)
        // wr_data_str = "1000000000000000000000000000000000000000000000000000000000000000...";
        wr_data_str = "0101020305040506070809_0A0B0C0D0E0F101112131415161718191A...";
    end
    
    // ========================================================================
    // Compute ECC and Byte Sum
    // ========================================================================
    compute_ecc_and_byte_sum(data, ecc_code, acc_sum);
    
    // ========================================================================
    // Instruction Setup
    // ========================================================================
    instruction = $sformat("A060_00_%s_ff_%s", high_1str, low_255str);
    apdu_old(instruction, "6104");
    
    instruction = $sformat("%02h_%02h_9000", ecc_code[15:0], acc_sum[15:0]);
    
    apdu_old("A0_C0_00_00_04", instruction);
    // instruction = $sformat("A007_000004_%h", 'h4000d008);
    // apdu_old(instruction, "6104");
    // apdu_old("A0_C0_00_00_04", "0000_9000");
    
    instruction = $sformat("A008_0100ff_%h_%s", addr, low_251str);
    apdu_old(instruction, "9000");
    
    instruction = $sformat("A008_010009_%h_%s", addr + 'hfb, high_5str);
    apdu_old(instruction, "9000");
    
    instruction = $sformat("A061_000008_%h_%02h_%02h", addr, ecc_code[15:0], acc_sum[15:0]);
    apdu_old(instruction, "6108");
    
    instruction = $sformat("5a00_0000_%h_%h_9000", ecc_code[15:0], acc_sum[15:0]);
    apdu_old("A0_C0_00_00_08", instruction);
    
    // apdu_old(instruction, "9000");
    
endtask

// ============================================================================
// Task: ecc_reg_case (Pre-modify sm_code)
// ============================================================================
task ecc_reg_case::pre_modify_sm_code();
endtask

// ============================================================================
// Result Check
// ============================================================================
    wait (testbench.u_tb_dut.u_design.u_ecc_reg.ecc_done, UVM_LOW);
    `uvm_info(get_full_name(), $sformat("ecc_code ok!!!"), UVM_LOW)
    
    cfg_chip.get_reg_value(status, "decode_result", UVM_LOW);
    `uvm_info(get_type_name(), $sformat("decode_result=%b", status), UVM_LOW);
    
    cfg_chip.get_field_value(status, "error_status", "ecc");
    
    // Result check
    if(status == 'h0) begin
        `uvm_info(get_full_name(), $sformat("ecc check ok!!!"), UVM_LOW)
    end
    else if(status == 2'b01) begin
        cfg_chip.get_field_value(error_b, "error_position_b", "decode_result", "ecc");
        cfg_chip.get_field_value(error_w, "error_position_w", "decode_result", "ecc");
        `uvm_info(get_type_name(), $sformat("ecc data check 1 bit error!!!,error_position_b=5'b%05b,error_position_w=6'b%06b", error_b, error_w), UVM_LOW)
    end
    else if(status == 2'b10) begin
        `uvm_info(get_type_name(), "ecc LRC check 1 bit error!!!", UVM_LOW)
    end
    else begin
        `uvm_info(get_type_name(), "ecc check 2 bit error!!!", UVM_LOW)
    end

endtask
