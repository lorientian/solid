`case_build_sm(ecc_reg_case, ecc_base_case) // E: Define or directive not d

function void ecc_reg_case::user_cfg();
endfunction

task ecc_reg_case::user_run();
    bit [31:0]  wr_data[$];
    bit [15:0]  ecc_code;
    bit [1:0]   status;
    bit [4:0]   error_b;
    bit [5:0]   error_w;
    bit [31:0]  decode_result;
    bit [31:0]  reg_rdata;
    bit         array_idx1;
    bit         bit_idx1;
    bit         array_idx2;
    bit         bit_idx2;

    for(int i=0;i<'d64; i=i+1)begin
        wr_data.push_back($random);
        $display("my_array[%0d] = 0x%h", i,wr_data[i]);
    end

    cfg_chip.set_field_value(1'b1, "ahbr_ecc_config", "gate_clk_con1", "sfrr_eg");
    ecc_cfg.randomize();
    //begin encode
    ecc_encode_reg(wr_data);
    wait (testbench.u_tb_dut.u_design.u_ecc_top.u_ecc_reg.ecc_done);
    `uvm_info(get_full_name(),$sformat("ecc encode ok!!!"),UVM_LOW)
    cfg_chip.get_field_value(ecc_code, "ecc_code", "ecc_code", "ecc");

    //create error
    if(ecc_cfg.err_state==0)begin
        `uvm_info(get_full_name(),$sformat("err_state=0"),UVM_LOW)
        ecc_decode_reg(ecc_code,wr_data);
    end
    
    else if (ecc_cfg.err_state==2'b01)begin//create 1bit error
        `uvm_info(get_full_name(),$sformat("err_state==01"),UVM_LOW)
        array_idx1 = $urandom_range(0,63);
        bit_idx1   = $urandom_range(0,31);
        wr_data[array_idx1][bit_idx1] = ~wr_data[array_idx1][bit_idx1];
        `uvm_info(get_full_name(),$sformat("err_data1[%d][%d]",array_idx1,bit_idx1),UVM_LOW)
        ecc_decode_reg(ecc_code,wr_data);
    end

    else if (ecc_cfg.err_state==2'b10)begin//create 2bit error
        `uvm_info(get_full_name(),$sformat("err_state==10"),UVM_LOW)
        array_idx1 = $urandom_range(0,63);
        bit_idx1   = $urandom_range(0,31);
        wr_data[array_idx1][bit_idx1] = ~wr_data[array_idx1][bit_idx1];
        `uvm_info(get_full_name(),$sformat("err_data1[%d][%d]",array_idx1,bit_idx1),UVM_LOW)
        do begin
            array_idx2 = $urandom_range(0,63);
            bit_idx2   = $urandom_range(0,31);
        end while((array_idx1 ==array_idx2)&&(bit_idx1 ==bit_idx2));
        wr_data[array_idx2][bit_idx2] = ~wr_data[array_idx2][bit_idx2];
        `uvm_info(get_full_name(),$sformat("err_data2[%d][%d]",array_idx2,bit_idx2),UVM_LOW)
        ecc_decode_reg(ecc_code,wr_data);
    end

    else if (ecc_cfg.err_state==2'b11)begin//create 1bit LRC error
        `uvm_info(get_full_name(),$sformat("err_state==11"),UVM_LOW)
        bit_idx1   = $urandom_range(0,16);
        ecc_code[bit_idx1] = ~ecc_code[bit_idx1];
        `uvm_info(get_full_name(),$sformat("ecc_ecc_code[%d]",bit_idx1),UVM_LOW)
        ecc_decode_reg(ecc_code,wr_data);
    end

    //begin decode
    wait (testbench.u_tb_dut.u_design.u_ecc_top.u_ecc_reg.ecc_done);
    `uvm_info(get_full_name(),$sformat("ecc decode ok!!!"),UVM_LOW)

    cfg_chip.get_reg_value(status, "decode_result", "ecc");
    `uvm_info(get_type_name(),$sformat("decode_result=%b",status), UVM_LOW)

    cfg_chip.get_field_value(status, "error_status", "decode_result", "ecc");

    //result check
    if(status=='h0)
        `uvm_info(get_full_name(),$sformat("ecc check ok!!!"),UVM_LOW)
    else if(status==2'b01)begin
        cfg_chip.get_field_value(error_b, "error_position_b", "decode_result","ecc");
        cfg_chip.get_field_value(error_w, "error_position_w", "decode_result","ecc");
        `uvm_info(get_type_name(),$sformat("ecc data check 1 bit error!!!,error_position_b=5'b%05b,error_position_w=6'b%06b",error_b,error_w), UVM_LOW)
    end
    else if (status==2'b10)
        `uvm_info(get_type_name(), "ecc LRC check 1 bit error!!!", UVM_LOW)
    else
        `uvm_info(get_type_name(), "ecc check 2 bit error!!!", UVM_LOW)
endtask

task ecc_reg_case::pre_modify_sm_code();
endtask
