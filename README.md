# DSP48A1 — Configurable DSP Slice in Verilog

A synthesizable **Verilog implementation of the Xilinx DSP48A1 DSP slice**, designed to model the datapath and configurable pipeline registers of the original FPGA DSP primitive.

The project implements the main DSP operations including **pre-addition/subtraction, multiplication, post-addition/subtraction, cascade paths, carry handling, and configurable pipelining**.

---

## 📌 Project Overview

The **DSP48A1** is a dedicated DSP block used in Xilinx FPGAs to efficiently implement arithmetic-intensive applications such as:

* Digital Signal Processing
* FIR Filters
* IIR Filters
* MAC (Multiply-Accumulate) operations
* Image Processing
* Audio Processing
* High-performance arithmetic datapaths

This project recreates the DSP48A1 functionality using **Verilog HDL**, including configurable registers and control logic.

### Main Datapath

```text
                    ┌─────────────┐
             D ────►│             │
                    │ Pre-Adder / │
             B ────►│  Subtractor │
                    └──────┬──────┘
                           │
                           ▼
A ───────────────────────► × ◄──── B
                           │
                           ▼
                      Multiplier
                         18 × 18
                           │
                           ▼
                        M [35:0]
                           │
                           ▼
                    ┌─────────────┐
             C ────►│             │
          PCIN ────►│   X / Z     │
           P ──────►│    MUXes    │
                    │             │
                    └──────┬──────┘
                           │
                           ▼
                  Post Adder/Subtractor
                           │
                           ▼
                       P [47:0]
                           │
                           ▼
                          PCOUT
```

---

## ✨ Features

* 18-bit `A`, `B`, and `D` inputs
* 48-bit `C` input
* 18 × 18 signed multiplication
* 36-bit multiplier output
* Configurable pre-adder/subtractor
* Configurable post-adder/subtractor
* 48-bit `P` output
* `PCIN` / `PCOUT` cascade path
* `BCIN` / `BCOUT` cascade path
* Configurable carry input selection
* Configurable pipeline registers
* Synchronous or asynchronous reset support
* Clock-enable support for individual registers
* Parameterized B input source
* Parameterized carry input source
* OPMODE-controlled datapath selection

---

# 🧩 Module Interface

```verilog
module DSP48A1 #(
    parameter A0REG = 0,
    parameter A1REG = 1,
    parameter B0REG = 0,
    parameter B1REG = 1,
    parameter CREG = 1,
    parameter DREG = 1,
    parameter MREG = 1,
    parameter PREG = 1,
    parameter CARRYINREG = 1,
    parameter CARRYOUTREG = 1,
    parameter OPMODEREG = 1,
    parameter RSTTYPE = "SYNC",
    parameter B_INPUT = "DIRECT",
    parameter CARRYINSEL = "OPMODE5"
)(
    input [17:0] A, B, D, BCIN,
    input [47:0] C, PCIN,
    input [7:0] OPMODE,
    input CLK, CARRYIN,

    input RSTA, RSTB, RSTC, RSTD,
    input RSTM, RSTP, RSTCARRYIN, RSTOPMODE,

    input CEA, CEB, CEC, CED,
    input CEM, CEP, CECARRYIN, CEOPMODE,

    output [17:0] BCOUT,
    output [47:0] P, PCOUT,
    output [35:0] M,
    output CARRYOUT, CARRYOUTF
);
```

---

# ⚙️ Configurable Pipeline Registers

One of the main features of the implementation is the ability to independently enable or disable pipeline registers.

| Register  | Width | Parameter     | Purpose                     |
| --------- | ----: | ------------- | --------------------------- |
| A0        |    18 | `A0REG`       | Input A pipeline            |
| A1        |    18 | `A1REG`       | A datapath pipeline         |
| B0        |    18 | `B0REG`       | Input B pipeline            |
| B1        |    18 | `B1REG`       | Pre-adder/output B pipeline |
| C         |    48 | `CREG`        | C input pipeline            |
| D         |    18 | `DREG`        | D input pipeline            |
| M         |    36 | `MREG`        | Multiplier pipeline         |
| P         |    48 | `PREG`        | Final output pipeline       |
| Carry In  |     1 | `CARRYINREG`  | Carry input pipeline        |
| Carry Out |     1 | `CARRYOUTREG` | Carry output pipeline       |
| OPMODE    |     8 | `OPMODEREG`   | Control signal pipeline     |

This allows the DSP block to be configured for different **latency, timing, and throughput requirements**.

---

# ➕ Pre-Adder / Subtractor

The pre-adder operates on `D` and `B0`.

The operation is controlled by:

```text
OPMODE[6]
```

### Operation

```verilog
wire [17:0] pre_addsub =
    (opmode_out[6]) ?
    (d_out - b0_out) :
    (d_out + b0_out);
```

| `OPMODE[6]` | Operation |
| ----------- | --------- |
| `0`         | `D + B`   |
| `1`         | `D - B`   |

The result can either be passed through the pre-adder or bypassed according to `OPMODE[4]`.

```verilog
wire [17:0] b1_mux =
    (opmode_out[4]) ?
    pre_addsub :
    b0_out;
```

---

# ✖️ 18 × 18 Multiplier

The DSP slice contains an **18-bit × 18-bit signed multiplier**.

```verilog
wire signed [17:0] signed_a = a1_out;
wire signed [17:0] signed_b = b1_out;

wire [35:0] M_mux = signed_a * signed_b;
```

### Output

```text
A × B → M[35:0]
```

The multiplier result can optionally be registered using `MREG`.

---

# 🔀 X and Z Multiplexers

The post-processing stage uses two 48-bit multiplexers controlled by `OPMODE`.

## X MUX

Controlled by:

```text
OPMODE[1:0]
```

| OPMODE[1:0] | X Source                        |
| ----------- | ------------------------------- |
| `00`        | `0`                             |
| `01`        | Sign-extended multiplier output |
| `10`        | Previous `P`                    |
| `11`        | `{D[11:0], A, B}`               |

The multiplier output is sign-extended from 36 bits to 48 bits.

```verilog
mux_x = { {12{M_mux[35]}}, M_mux };
```

## Z MUX

Controlled by:

```text
OPMODE[3:2]
```

| OPMODE[3:2] | Z Source     |
| ----------- | ------------ |
| `00`        | `0`          |
| `01`        | `PCIN`       |
| `10`        | Previous `P` |
| `11`        | `C`          |

This allows the DSP slice to support operations such as accumulation and cascading between DSP blocks.

---

# ➕ Post-Adder / Subtractor

The final arithmetic stage operates on the selected X and Z operands.

The operation is controlled by:

```text
OPMODE[7]
```

```verilog
wire [48:0] post_addsub =
    (opmode_out[7]) ?
    (ext_mux_z - (ext_mux_x + carryin_out)) :
    (ext_mux_z + ext_mux_x + carryin_out);
```

| `OPMODE[7]` | Operation     |
| ----------- | ------------- |
| `0`         | `Z + X + CIN` |
| `1`         | `Z - X - CIN` |

The arithmetic is performed using **49-bit intermediate signals** to preserve the carry bit and avoid unintended Verilog truncation.

```verilog
wire [48:0] ext_mux_x = mux_x;
wire [48:0] ext_mux_z = mux_z;
```

The final result is:

```text
P = post_addsub[47:0]
CARRYOUT = post_addsub[48]
```

---

# 🔗 Cascade Paths

The implementation supports two important DSP cascade paths.

## B Cascade

```text
BCIN → B0 → B1 → BCOUT
```

The B source is configurable through:

```verilog
parameter B_INPUT = "DIRECT";
```

Possible sources:

```text
DIRECT
CASCADE
```

## P Cascade

```text
PCIN → Z MUX → Post-Adder → P → PCOUT
```

This allows multiple DSP blocks to be connected together for larger arithmetic datapaths.

---

# 🚦 Carry Input

The carry input source is configurable through:

```verilog
parameter CARRYINSEL = "OPMODE5";
```

The implementation supports:

```text
CARRYIN
OPMODE5
```

The selected carry signal is optionally registered using `CARRYINREG`.

---

# 🔄 Reset and Clock Enable

Every pipeline stage has independent:

* Reset input
* Clock-enable input
* Register-enable parameter

For example:

```verilog
dsp_reg #(
    .WIDTH(18),
    .RSTTYPE(RSTTYPE),
    .REG_EN(A0REG)
) reg_A0 (
    .clk(CLK),
    .rst(RSTA),
    .ce(CEA),
    .d_in(A),
    .q_out(a0_out)
);
```

This makes the architecture highly configurable and allows unused pipeline stages to be bypassed.

---

# 🛠️ Design Considerations

During implementation, particular attention was given to **signed arithmetic and Verilog width handling**.

### Signed multiplication

The multiplier operands are explicitly treated as signed:

```verilog
wire signed [17:0] signed_a = a1_out;
wire signed [17:0] signed_b = b1_out;
```

This ensures that negative values are correctly represented during multiplication.

### 49-bit post-adder

The post-adder uses 49-bit intermediate signals:

```text
48-bit X
48-bit Z
     +
49-bit result
```

The extra bit preserves the carry output instead of allowing Verilog to truncate it during arithmetic.

---

# 📁 Suggested Project Structure

```text
DSP48A1/
│
├── RTL_Codes/
│   ├── DSP48A1.v
│   └── dsp_reg.v
│
├── Testbench/
│   └── DSP48A1_tb.v
│
├── Simulation/
│   └── ...
│
└── README.md
```

---

# 🧪 Verification

The design can be verified using a Verilog testbench by applying different combinations of:

* Multiplication
* Addition
* Subtraction
* Multiply-accumulate
* Multiply-subtract
* Pre-addition
* Pre-subtraction
* `PCIN` cascading
* `BCIN` cascading
* Carry input
* Different register configurations
* Synchronous/asynchronous reset
* Clock-enable behavior

A reference model can be used to compare the generated:

```text
M
P
PCOUT
BCOUT
CARRYOUT
```

against the expected DSP48A1 behavior.

---

# 📚 Technologies

* **Verilog HDL**
* **Xilinx DSP48A1 Architecture**
* **RTL Design**
* **Digital Design**
* **FPGA Architecture**
* **Pipeline Design**
* **Parameterized Hardware Design**

---

# 🎯 Learning Objectives

This project demonstrates practical understanding of:

* RTL architecture design
* Parameterized Verilog modules
* Datapath design
* Pipeline registers
* Multiplexer-based datapath control
* Signed arithmetic
* Carry propagation
* FPGA DSP architectures
* Cascade-based arithmetic
* Clock enables and reset strategies
* Hardware timing/latency trade-offs

---

# 👨‍💻 Author

**Basel Sherif**

Electronics & Communication Engineering
Cairo University

---

## ⭐ Project Summary

This project implements a configurable **DSP48A1-style FPGA DSP slice in Verilog**, combining an 18×18 multiplier, pre-adder/subtractor, post-adder/subtractor, carry logic, cascade interfaces, and independently configurable pipeline stages.

The goal is to reproduce the functionality of a dedicated FPGA DSP block at the RTL level while maintaining a modular and parameterized architecture suitable for simulation, synthesis, and further FPGA-based DSP applications.
