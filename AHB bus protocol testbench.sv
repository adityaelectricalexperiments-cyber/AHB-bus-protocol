// Code your testbench here
// or browse Examples
interface ahb_if;
  logic hclk;
  logic hrstn;//active low signal
  logic [31:0]haddr;
  logic [1:0]htrans;
  logic hwrite;
  logic hsel;
  logic [2:0]hsize;
  logic [2:0]hburst;
  logic [31:0]hwdata;
  logic [1:0]hresp;
  logic hready;
  logic [31:0]hrdata;
  logic [31:0]next_addr;
endinterface

class transaction;
  rand bit[31:0]haddr;
  rand bit[31:0]hwdata;
  rand bit hwrite;
  bit [1:0]htrans;
  bit hsel;
  rand bit [2:0]hsize;
  rand bit [2:0]hburst;
  bit [1:0]hresp;
  bit hready;
  bit [31:0]hrdata;
  rand bit[4:0]ulen;
  
  constraint addr{haddr==5;}
  constraint write{hwrite dist{1:/1,0:/1};}
  constraint ulen_r{ulen==5;}
  constraint burst{hburst==3'b111;}
  
  function transaction copy();
    copy=new();
    copy.haddr=this.haddr;
    copy.hwdata=this.hwdata;
    copy.hwrite=this.hwrite;
    copy.htrans=this.htrans;
    copy.hsel=this.hsel;
    copy.hsize=this.hsize;
    copy.hburst=this.hburst;
    copy.hresp=this.hresp;
    copy.hready=this.hready;
    copy.hrdata=this.hrdata;
    copy.ulen=this.ulen;
  endfunction
endclass

class generator;
  transaction tr;
  mailbox#(transaction) mbx;
  mailbox#(bit[4:0]) gmbx;
  event done;
  event dnext;
  event snext;
  int count=0;
  
  function new(mailbox#(transaction) mbx,mailbox#(bit[4:0]) gmbx);
    this.mbx=mbx;
    this.gmbx=gmbx;
    tr=new();
  endfunction
  
  task run();
    repeat(count)
      begin
        assert(tr.randomize())else $error("RANDOMIZATION FAILED");
        $display("[GEN]:hwrite:[%0d]:hwdata:[%0d]:haddr:[%0d]",tr.hwrite,tr.hwdata,tr.haddr);
        mbx.put(tr.copy());
        gmbx.put(tr.ulen);
        @(dnext);
        @(snext);
      end
    ->done;
  endtask
endclass

class driver;
  virtual ahb_if f;
  transaction tt;
  mailbox#(transaction) mbx;
  event dnext;
  
  function new(mailbox#(transaction) mbx);
    this.mbx=mbx;
  endfunction
  
  task reset();
    f.hrstn<=1'b0;
    f.haddr<=0;
    f.hwdata<=0;
    f.hsel<=0;
    f.hwrite<=0;
    f.hsize<=0;
    f.htrans<=2'b00;
    repeat(5)@(posedge f.hclk);
    f.hrstn<=1'b1;
    @(posedge f.hclk);
    $display("-------------------[DRV]:RESET DONE---------------------");
  endtask
  //single transfer write
  task single_wr();
    $display("[DRV]:SINGLE_WR MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b000;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hwrite:[%0d]:hsel:[%0d]:hwdata:[%0d]:haddr:[%0d]:hburst:[%0d]:hsize:[%0d]",f.hwrite,f.hsel,f.hwdata,f.haddr,f.hburst,f.hsize);
    ->dnext;
  endtask
  //single transfer read
  task single_rd();
    $display("[DRV]:SINGLE_RD MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b000;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hwrite:[%0d]:hsel:[%0d]:hwdata:[%0d]:haddr:[%0d]:hburst:[%0d]:hsize:[%0d]",f.hwrite,f.hsel,f.hwdata,f.haddr,f.hburst,f.hsize);
    ->dnext;
  endtask
  //unspecified length write
  task unicr_wr();
    $display("[DRV]:UNINCR_WR MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b001;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]",f.haddr,f.hwdata,f.hburst);
    repeat(tt.ulen-1)begin
      f.hwdata<=$urandom_range(1,50);
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]",f.haddr,f.hwdata,f.hburst);
    end
    ->dnext;
  endtask
  //unspecified length increment read
  task unicr_rd();
    $display("[DRV]:UNICR_RD MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b001;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]",f.haddr,f.hwdata,f.hburst);
    repeat(tt.ulen-1)begin
      f.hwdata<=0;
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]",f.haddr,f.hwdata,f.hburst);
    end
    ->dnext;
  endtask
  //wrap4 write
  task wrap4_wr();
    $display("[DRV]:WRAP4_WR MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b010;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(3)begin
      f.hwdata<=$urandom_range(1,50);
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:haddr:[%0d]:hwdata:[%0d],hburst:[%0d]",f.haddr,f.hwdata,f.hburst);
    end
    ->dnext;
  endtask
  //wrap4 read
  task wrap4_rd();
    $display("[DRV]:WRAP4_RD MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b010;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(3)begin
      f.hwdata<=0;
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:haddr:[%0d]:hwdata:[%0d],hburst:[%0d]",f.haddr,f.hwdata,f.hburst);
    end
    ->dnext;
  endtask
  //icr4 write
  task icr4_wr();
    $display("[DRV]:ICR4_WR MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b011;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(3)begin
      f.hwdata<=$urandom_range(1,50);
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //icr4 read
  task icr4_rd();
    $display("[DRV]:ICR4_RD MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b011;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(3)begin
      f.hwdata<=0;
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //wrap8 write
  task wrap8_wr();
    $display("[DRV]:WRAP8_WR MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b100;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(7)begin
      f.hwdata<=$urandom_range(1,50);
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //wrap8 read
  task wrap8_rd();
    $display("[DRV]:WRAP8_RD MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b100;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(7)begin
      f.hwdata<=0;
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //icr8 write
  task icr8_wr();
    $display("[DRV]:ICR8_WR MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b101;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(7)begin
      f.hwdata<=$urandom_range(1,50);
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //icr8 read
  task icr8_rd();
    $display("[DRV]:ICR8_RD MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b101;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(7)begin
      f.hwdata<=0;
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //wrap16 write
  task wrap16_wr();
    $display("[DRV]:WRAP16_WR MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b110;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    repeat(15)begin
      f.hwdata<=$urandom_range(1,50);
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //wrap16 read
   task wrap16_rd();
    $display("[DRV]:WRAP16_RD MODE!");
    @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b110;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
     repeat(15)begin
      f.hwdata<=0;
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //icr 16 write
   task icr16_wr();
     $display("[DRV]:ICR16_WR MODE!");
     @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b1;
    f.hsel<=1'b1;
    f.hburst<=3'b111;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=$urandom_range(1,50);
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
     repeat(15)begin
      f.hwdata<=$urandom_range(1,50);
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //icr16 read
   task icr16_rd();
     $display("[DRV]:ICR16_RD MODE!");
     @(posedge f.hclk);
    f.hrstn<=1'b1;
    f.hwrite<=1'b0;
    f.hsel<=1'b1;
    f.hburst<=3'b111;
    f.hsize<=3'b010;
    f.haddr<=tt.haddr;
    f.hwdata<=0;
    f.htrans<=2'b00;
    @(posedge f.hready);
    @(posedge f.hclk);
    $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
     repeat(15)begin
      f.hwdata<=0;
      f.htrans<=2'b01;
      @(posedge f.hready);
      @(posedge f.hclk);
      $display("[DRV]:hburst:[%0d]:hwdata:[%0d]:haddr:[%0d]",f.hburst,f.hwdata,f.haddr);
    end
    ->dnext;
  endtask
  //run
  task run();
    forever begin
      mbx.get(tt);
      if(tt.hwrite==1'b1)begin
        case(tt.hburst)
          3'b000:single_wr();
          3'b001:unicr_wr();
          3'b010:wrap4_wr();
          3'b011:icr4_wr();
          3'b100:wrap8_wr();
          3'b101:icr8_wr();
          3'b110:wrap16_wr();
          3'b111:icr16_wr();
        endcase
      end
      else begin
        case(tt.hburst)
          3'b000:single_rd();
          3'b001:unicr_rd();
          3'b010:wrap4_rd();
          3'b011:icr4_rd();
          3'b100:wrap8_rd();
          3'b101:icr8_rd();
          3'b110:wrap16_rd();
          3'b111:icr16_rd();
        endcase
      end
    end
  endtask
endclass
class monitor;
  virtual ahb_if f;
  transaction ts;
  mailbox#(transaction) sbx;
  mailbox#(bit[4:0]) gmbx;
  int len=0;
  bit[4:0] temp;
  
  
  function new(mailbox#(transaction) sbx, mailbox#(bit[4:0]) gmbx);
    this.sbx=sbx;
    this.gmbx=gmbx;
  endfunction
  
  //single write
  task single_wr();
      @(posedge f.hready);
      @(posedge f.hclk);
      ts.haddr=f.next_addr;
      ts.hwdata=f.hwdata;
      ts.hburst=f.hburst;
      ts.hwrite=f.hwrite;
      sbx.put(ts);
      $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
      @(posedge f.hclk);
  endtask
  //single read
   task single_rd();
      @(posedge f.hready);
      @(posedge f.hclk);
      ts.haddr=f.next_addr;
      ts.hrdata=f.hrdata;
      ts.hburst=f.hburst;
      ts.hwrite=f.hwrite;
      sbx.put(ts);
      $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
      @(posedge f.hclk);
   endtask
  //unicr write
   task unicr_wr();
      gmbx.get(temp);
      repeat(temp)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwdata=f.hwdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
   endtask
  //unicr read
  task unicr_rd();
      gmbx.get(temp);
      repeat(temp)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        ts.hrdata=f.hrdata;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //wrap4 write
  task wrap4_wr();
      repeat(4)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwdata=f.hwdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
      $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //wrap4 read
  task wrap4_rd();
      repeat(4)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hrdata=f.hrdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //icr4 write
  task icr4_wr();
      repeat(4)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwdata=f.hwdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
      $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //icr4 read
  task icr4_rd();
      repeat(4)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hrdata=f.hrdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //wrap8 write
  task wrap8_wr();
      repeat(8)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwdata=f.hwdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
      $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //wrap8 read
  task wrap8_rd();
      repeat(8)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hrdata=f.hrdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //icr8 write
  task icr8_wr();
      repeat(8)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwdata=f.hwdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
      $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //icr8 read
  task icr8_rd();
      repeat(8)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hrdata=f.hrdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //wrap16 write
  task wrap16_wr();
      repeat(16)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwdata=f.hwdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //wrap16 read
  task wrap16_rd();
      repeat(16)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwrite=f.hwrite;
        ts.hrdata=f.hrdata;
        ts.hburst=f.hburst;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //icr16 write
  task icr16_wr();
      repeat(16)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hwdata=f.hwdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hwdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hwdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //icr16 read
  task icr16_rd();
      repeat(16)begin
        @(posedge f.hready);
        @(posedge f.hclk);
        ts.haddr=f.next_addr;
        ts.hrdata=f.hrdata;
        ts.hburst=f.hburst;
        ts.hwrite=f.hwrite;
        sbx.put(ts);
        $display("[MON]:haddr:[%0d]:hrdata:[%0d]:hburst:[%0d]:hwrite:[%0d]",ts.haddr,ts.hrdata,ts.hburst,ts.hwrite);
        @(posedge f.hclk);
      end
  endtask
  //run
  task run();
    ts=new();
    forever begin
      @(posedge f.hclk);
      if(f.hrstn && f.hsel && f.hwrite)
        begin
          case(f.hburst)
            3'b000:single_wr();
            3'b001:unicr_wr();
            3'b010:wrap4_wr();
            3'b011:icr4_wr();
            3'b100:wrap8_wr();
            3'b101:icr8_wr();
            3'b110:wrap16_wr();
            3'b111:icr16_wr();
          endcase
        end
      else if(f.hrstn && f.hsel && !f.hwrite)
        begin
           case(f.hburst)
            3'b000:single_rd();
            3'b001:unicr_rd();
            3'b010:wrap4_rd();
            3'b011:icr4_rd();
            3'b100:wrap8_rd();
            3'b101:icr8_rd();
            3'b110:wrap16_rd();
            3'b111:icr16_rd();
          endcase
        end
    end
  endtask
endclass

class scoreboard;
  transaction tu;
  mailbox#(transaction) smbx;
  event snext;
  bit [7:0]data[256]='{default:12};
  bit[31:0]rdata;
  int count=0;
  int len=0;
  
  
  function new(mailbox#(transaction) smbx);
    this.smbx=smbx;
  endfunction
  
  task run();
    forever begin
      smbx.get(tu);
      if(tu.hwrite==1'b1)begin
        $display("[SCO]:DATA WRITE!");
        data[tu.haddr]=tu.hwdata[7:0];
        data[tu.haddr+1]=tu.hwdata[15:8];
        data[tu.haddr+2]=tu.hwdata[23:16];
        data[tu.haddr+3]=tu.hwdata[31:24];
      end
      else if(tu.hwrite==1'b0) begin
        $display("[SC0]:DATA READ!");
        rdata={data[tu.haddr+3],data[tu.haddr+2],data[tu.haddr+1],data[tu.haddr]};
        if(tu.hrdata == 32'h0c0c0c0c)    
             $display("[SCO] : EMPTY LOCATION READ");
        else if(tu.hrdata==rdata)begin
          $display("[SC0]:DATA MATCHED!");
        end
        else begin
          $display("[SC0]:DATA MISMATCHED!");
        end
      end
      ->snext;
    end
  endtask
endclass

module tb;
  ahb_if f();
  mailbox#(transaction) gdmbx,msmbx;
  mailbox#(bit[4:0]) gmbx;
  generator gen;
  driver drv;
  monitor mon;
  scoreboard sco;
  event dnext;
  event snext;
  
  ahb_slave dut(f.hclk,f.hrstn,f.haddr,f.htrans,f.hwrite,f.hsel,f.hsize,f.hburst,f.hwdata,f.hresp,f.hready,f.hrdata);
  
  initial f.hclk<=0;
  always #10 f.hclk<=~f.hclk;
  
  initial begin
    gdmbx=new();
    msmbx=new();
    gmbx=new();
    gen=new(gdmbx,gmbx);
    drv=new(gdmbx);
    mon=new(msmbx,gmbx);
    sco=new(msmbx);
    gen.dnext=dnext;
    gen.snext=snext;
    drv.dnext=dnext;
    sco.snext=snext;
    drv.f=f;
    mon.f=f;
    gen.count=3;
  end
  
  initial begin
    drv.reset();
    fork
      gen.run();
      drv.run();
      mon.run();
      sco.run();
    join_none
    wait(gen.done.triggered);
    $finish();
  end
  assign f.next_addr = dut.next_addr;
endmodule
  
  
  
  
  
        
        
        
        
      
      
      
      
    
    
  
  
          
            
    
    
    
    
        
  
      
      
    
  
  
  
      
    
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
    
    
    
      
      
      
    
    
    
    
    
    
    
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
