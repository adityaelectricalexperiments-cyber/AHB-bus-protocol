// Code your design here
`define NON_SEQ     2'b00
`define SEQ 	    2'b01
`define BUSY 	    2'b10
`define IDLE        2'b11
 
`define OKAY  2'b00
`define ERROR 2'b01
`define RETRY 2'b10
`define SPLIT 2'b11
module ahb_slave(input hclk,
                 input hrstn,//active low signal
                 input [31:0]haddr,
                 input [1:0]htrans,
                 input hwrite,
                 input hsel,
                 input [2:0]hsize,
                 input [2:0]hburst,
                 input [31:0]hwdata,
                 output reg [1:0]hresp,
                 output reg hready,
                 output reg [31:0]hrdata
                );
  reg [7:0]mem[256]='{default:12};
  ///////////////////////////////////////////////////////////////
  function bit[31:0] single_wr(input bit[31:0] addr,input bit[2:0]hsize);
    unique case(hsize)
      3'b000:begin
        mem[addr]=hwdata[7:0];
      end
      3'b001:begin
        mem[addr]=hwdata[7:0];
        mem[addr+1]=hwdata[15:8];
      end
      3'b010:begin
        mem[addr]=hwdata[7:0];
        mem[addr+1]=hwdata[15:8];
        mem[addr+2]=hwdata[23:16];
        mem[addr+3]=hwdata[31:24];
      end
    endcase
    return addr;
  endfunction
  ////////////////////////////////////////////////////////////////////////
  function bit[31:0] unicr_wr(input bit[31:0]addr,input bit[2:0]hsize);
    bit[31:0] raddr;
    unique case(hsize)
      3'b000:begin 
        mem[addr]=hwdata[7:0];
        raddr=addr+1;
      end
      3'b001:begin
        mem[addr]=hwdata[7:0];
        mem[addr+1]=hwdata[15:8];
        raddr=addr+2;
      end
      3'b010:begin
        mem[addr]=hwdata[7:0];
        mem[addr+1]=hwdata[15:8];
        mem[addr+2]=hwdata[23:16];
        mem[addr+3]=hwdata[31:24];
        raddr=addr+4;
      end
    endcase
    return raddr;
  endfunction
  ///////////////////////////////////////////////////////////////////////////
  function bit[7:0] boundery(input bit[2:0]hburst,input [2:0]hsize);
    bit[7:0] temp;
    unique case(hsize)
      3'b000:begin
        unique case(hburst)
          3'b010:begin
            temp=4*1;
          end
          3'b100:begin
            temp=8*1;
          end
          3'b110:begin
            temp=16*1;
          end
        endcase
      end
      3'b001:begin
        unique case(hburst)
          3'b010: temp=4*2;
          3'b100: temp=8*2;
          3'b110: temp=16*2;
        endcase
      end
      3'b010:begin
        unique case(hburst)
          3'b010: temp=4*4;
          3'b100: temp=8*4;
          3'b110: temp=16*4;
        endcase
      end
    endcase
    return temp;
  endfunction
  ////////////////////////////////////////////////////////////////////////
  function bit[31:0] wrap_wr(input [7:0]addr,input[7:0] boundery,input [2:0]hsize);
    bit[31:0] addr1,addr2,addr3,addr4;
    unique case(hsize)
      3'b000:begin
        mem[addr]=hwdata[7:0];
        if((addr+1)%boundery==0)
          begin
            addr1=(addr+1)-boundery;
          end
        else
          addr1=addr+1;
        return addr1;
      end
      3'b001:begin
        mem[addr]=hwdata[7:0];
        if((addr+1)%boundery==0)
          begin
            addr1=(addr+1)-boundery;
          end
        else
          addr1=addr+1;
        mem[addr1]=hwdata[15:8];
        if((addr1+1)%boundery==0)
          begin
            addr2=(addr1+1)-boundery;
          end
        else
          addr2=addr1+1;
        return addr2;
      end
      3'b010:begin
        mem[addr]=hwdata[7:0];
        if((addr+1)%boundery==0)
          begin
            addr1=(addr+1)-boundery;
          end
        else
          addr1=addr+1;
        mem[addr1]=hwdata[15:8];
        if((addr1+1)%boundery==0)
          begin
            addr2=(addr+1)-boundery;
          end
        else
          addr2=addr1+1;
        mem[addr2]=hwdata[23:16];
        if((addr2+1)%boundery==0)
          begin
            addr3=(addr2+1)-boundery;
          end
        else
          addr3=addr2+1;
        mem[addr3]=hwdata[31:24];
        if((addr3+1)%boundery==0)
          begin
            addr4=(addr3+1)-boundery;
          end
        else
          addr4=addr3+1;
        return addr4;
      end
    endcase
  endfunction
  ///////////////////////////////////////////////////////////////////
  function bit[31:0] icr_wr(input bit[31:0]addr,input bit[2:0]hsize);
    bit[31:0]raddr;
    unique case(hsize)
      3'b000:begin 
        mem[addr]=hwdata[7:0];
        raddr=addr+1;
      end
      3'b001:begin
        mem[addr]=hwdata[7:0];
        mem[addr+1]=hwdata[15:8];
        raddr=addr+2;
      end
      3'b010:begin
        mem[addr]=hwdata[7:0];
        mem[addr+1]=hwdata[15:8];
        mem[addr+2]=hwdata[23:16];
        mem[addr+3]=hwdata[31:24];
        raddr=addr+4;
      end
    endcase
    return raddr;
  endfunction    
  ///////////////////////////////////////////////////////////////////
  function bit[31:0] unicr_rd(bit[31:0]addr,bit[2:0]hsize);
    bit[31:0]raddr;
    unique case(hsize)
      3'b000:begin
        hrdata[7:0]=mem[addr];
        raddr=addr+1;
      end
      3'b001:begin
        hrdata[7:0]=mem[addr];
        hrdata[15:8]=mem[addr+1];
        raddr=addr+2;
      end
      3'b010:begin
        hrdata[7:0]=mem[addr];
        hrdata[15:8]=mem[addr+1];
        hrdata[23:16]=mem[addr+2];
        hrdata[31:24]=mem[addr+3];
        raddr=addr+4;
      end
    endcase
    return raddr;
  endfunction
  /////////////////////////////////////////////////////////////////////
  function bit[31:0] single_rd(bit[31:0] addr,bit[2:0]hsize);
    unique case(hsize)
      3'b000:begin
        hrdata[7:0]=mem[addr];
      end
      3'b001:begin
        hrdata[7:0]=mem[addr];
        hrdata[15:8]=mem[addr+1];
      end
      3'b010:begin
        hrdata[7:0]=mem[addr];
        hrdata[15:8]=mem[addr+1];
        hrdata[23:16]=mem[addr+2];
        hrdata[31:24]=mem[addr+3];
      end
    endcase
    return addr;
  endfunction
  ////////////////////////////////////////////////////////////////////
  function bit[31:0] wrap_rd(input bit[31:0] addr,input bit[7:0]boundery,input bit[2:0]hsize);
    bit[31:0] addr1,addr2,addr3,addr4;
    unique case(hsize)
      3'b000:begin
        hrdata[7:0]=mem[addr];
        if((addr+1)%boundery==0)
          begin
            addr1=(addr+1)-boundery;
          end
        else
          addr1=addr+1;
        return addr1;
      end
      3'b001:begin
        hrdata[7:0]=mem[addr];
        if((addr+1)%boundery==0)
          begin
            addr1=(addr+1)-boundery;
          end
        else
          addr1=addr+1;
        hrdata[15:8]=mem[addr1];
        if((addr1+1)%boundery==0)
          begin
            addr2=(addr1+1)-boundery;
          end
        else
          addr2=addr1+1;
        return addr2;
      end
      3'b010:begin
        hrdata[7:0]=mem[addr];
        if((addr+1)%boundery==0)
          begin
            addr1=(addr+1)-boundery;
          end
        else
          addr1=addr+1;
        hrdata[15:8]=mem[addr1];
        if((addr1+1)%boundery==0)
          begin
            addr2=(addr1+1)-boundery;
          end
        else
          addr2=addr1+1;
        hrdata[23:16]=mem[addr2];
        if((addr2+1)%boundery==0)
          begin
            addr3=(addr2+1)-boundery;
          end
        else
          addr3=addr2+1;
        hrdata[31:24]=mem[addr3];
        if((addr3+1)%boundery==0)
          begin
            addr4=(addr3+1)-boundery;
          end
        else
          addr4=addr3+1;
        return addr4;
      end
    endcase
  endfunction
  ///////////////////////////////////////////////////////////////////
  function bit[31:0] icr_rd(input bit[31:0] addr,input bit[2:0]hsize);
    bit[31:0]raddr;
    unique case(hsize)
      3'b000:begin
        hrdata[7:0]=mem[addr];
        raddr=addr+1;
      end
      3'b001:begin
        hrdata[7:0]=mem[addr];
        hrdata[15:8]=mem[addr+1];
        raddr=addr+2;
      end
      3'b010:begin 
        hrdata[7:0]=mem[addr];
        hrdata[15:8]=mem[addr+1];
        hrdata[23:16]=mem[addr+2];
        hrdata[31:24]=mem[addr+3];
        raddr=addr+4;
      end
    endcase
    return raddr;
  endfunction
  /////////////////////////////////////////////////////////////////////////
  typedef enum{idle=0,check_mode=1,write=2,read=3,addr_decode=4}state_type;
  state_type state,next_state;
  
  always_ff@(posedge hclk)
    begin
      if(!hrstn)
        state<=idle;
      else
        state<=next_state;
    end
  int len_count=0;
  reg first=0;
  reg [31:0]retaddr;
  reg [31:0]next_addr;
  reg [7:0]wboundery;
  //////////////////////////////////////////////////////////////////////////
  always_comb
    begin
      case(state)
        idle:begin
          next_state=check_mode;
          hready=1'b0;
          len_count=0;
          first=0;
          hresp=`OKAY;
        end
        check_mode:begin
          hready=1'b0;
          if(hrstn && hsel && hwrite)
            begin
              if(haddr<256)
                begin
                  next_state=addr_decode;
                end
              else
                begin
                  hresp=`ERROR;
                  next_state=idle;
                end
            end
          else if(hrstn && hsel && !hwrite)
            begin
              if(haddr<256)
                begin
                  next_state=addr_decode;
                end
              else begin
                hresp=`ERROR;
                next_state=idle;
              end
            end
        end
        addr_decode:begin
          if(htrans==`NON_SEQ)
            begin
              next_addr=haddr;
              if(hwrite)
                next_state=write;
              else
                next_state=read;
            end
          else if(htrans==`SEQ)
            begin
              next_addr=retaddr;
              if(hwrite)
                next_state=write;
              else
                next_state=read;
            end
        end
        write:begin
          case(hburst)
            //single transfer write
            3'b000:begin
              retaddr=single_wr(next_addr,hsize);
              hready=1'b1;
              hresp=`OKAY;
              next_state=idle;
            end
            //increment with undefind length write
            3'b001:begin
              hready=1'b1;
              retaddr=unicr_wr(next_addr,hsize);
              hresp=`OKAY;
              case(hsize)
                3'b000:begin if(len_count<128)
                  begin
                    len_count=len_count+1;
                    next_state=check_mode;
                  end
                  else begin
                    len_count=0;
                    next_state=idle;
                  end
                end
                3'b001:begin if(len_count<64)
                  begin
                    len_count=len_count+1;
                    next_state=check_mode;
                  end
                  else begin
                    len_count=0;
                    next_state=idle;
                  end
                end
                3'b010:begin if(len_count<32)
                  begin
                    len_count=len_count+1;
                    next_state=check_mode;
                  end
                  else begin
                    len_count=0;
                    next_state=idle;
                  end
                end
              endcase
            end
            //wrap4 write
            3'b010:begin
              hready=1'b1;
              wboundery=boundery(hburst,hsize);
              retaddr=wrap_wr(next_addr,wboundery,hsize);
              hresp=`OKAY;
              if(len_count<=2)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else
                begin
                  len_count=0;
                  next_state=idle;
                end
            end
            //4 beat incrementing write
            3'b011:begin
              hready=1'b1;
              retaddr=icr_wr(next_addr,hsize);
              hresp=`OKAY;
              if(len_count<=2)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
            //wrap8 write
            3'b100:begin
              hready=1'b1;
              wboundery=boundery(hburst,hsize);
              retaddr=wrap_wr(next_addr,wboundery,hsize);
              hresp=`OKAY;
              if(len_count<=6)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else
                begin
                  len_count=0;
                  next_state=idle;
                end
            end
            //increment 8 write
            3'b101:begin
              hready=1'b1;
              retaddr=icr_wr(next_addr,hsize);
              hresp=`OKAY;
              if(len_count<=6)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
            //wrap16 write
            3'b110:begin
              hready=1'b1;
              wboundery=boundery(hburst,hsize);
              retaddr=wrap_wr(next_addr,wboundery,hsize);
              hresp=`OKAY;
              if(len_count<=14)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
            //incrementing 16 write
            3'b111:begin
              hready=1'b1;
              retaddr=icr_wr(next_addr,hsize);
              hresp=`OKAY;
              if(len_count<=14)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
          endcase
        end
        read:begin
          case(hburst)
            //single transfer read
            3'b000:begin
              retaddr=single_rd(next_addr,hsize);
              hready=1'b1;
              hresp=`OKAY;
              next_state=idle;
            end
            //increment with undefind length read
            3'b001:begin
              hready=1'b1;
              retaddr=unicr_rd(next_addr,hsize);
              hresp=`OKAY;
              case(hsize)
                3'b000:begin if(len_count<128)
                  begin
                    len_count=len_count+1;
                    next_state=check_mode;
                  end
                  else begin
                    len_count=0;
                    next_state=idle;
                  end
                end
                 3'b001:begin if(len_count<64)
                  begin
                    len_count=len_count+1;
                    next_state=check_mode;
                  end
                  else begin
                    len_count=0;
                    next_state=idle;
                  end
                end
                3'b010:begin if(len_count<32)
                  begin
                    len_count=len_count+1;
                    next_state=check_mode;
                  end
                  else begin
                    len_count=0;
                    next_state=idle;
                  end
                end
              endcase
            end
            //wrap4 read
            3'b010:begin
              hready=1'b1;
              wboundery=boundery(hburst,hsize);
              retaddr=wrap_rd(next_addr,wboundery,hsize);
              hresp=`OKAY;
              if(len_count<=2)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else
                begin
                  next_state=idle;
                  len_count=0;
                end
            end
            //4 beat incrementing read
            3'b011:begin
              hready=1'b1;
              retaddr=icr_rd(next_addr,hsize);
              hresp=`OKAY;
              if(len_count<=2)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
             //wrap8 read
            3'b100:begin
              hready=1'b1;
              wboundery=boundery(hburst,hsize);
              retaddr=wrap_rd(next_addr,wboundery,hsize);
              hresp=`OKAY;
              if(len_count<=6)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else
                begin
                  len_count=0;
                  next_state=idle;
                end
            end
            //increment 8 read
            3'b101:begin
              hready=1'b1;
              retaddr=icr_rd(next_addr,hsize);
              hresp=`OKAY;
              if(len_count<=6)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
             //wrap16 read
            3'b110:begin
              hready=1'b1;
              wboundery=boundery(hburst,hsize);
              retaddr=wrap_rd(next_addr,wboundery,hsize);
              hresp=`OKAY;
              if(len_count<=14)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
             //incrementing 16 read
            3'b111:begin
              hready=1'b1;
              retaddr=icr_rd(next_addr,hsize);
              hresp=`OKAY;
              if(len_count<=14)begin
                len_count=len_count+1;
                next_state=check_mode;
              end
              else begin
                len_count=0;
                next_state=idle;
              end
            end
          endcase
        end
      endcase
    end
endmodule
            
              
          
              
              
            
            
                
              
            
            
              
              
        
          
                  
              
              
  
  
        
        
        
            
            
            
        
               
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
      
        
        
    
                 
