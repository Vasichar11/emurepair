# Batch-repair cells using HTCondor

## Tutorial for single volume cell repair 
https://codimd.web.cern.ch/UBgwqCuoTj-4QGRt5Y8VLA#

## Contents - 2 PARTS

### 1) WHAT TO REPAIR
| File/Dir | Description |
|----------|-------------|
| `check_t_all.sh` | Produce all brick tracking plots tr.png |
| `brick_status.py` | Generates brick status table based ONLY on cell *.cp, *.mos filesize (adjusted to brick). This coincides many times with the actual issue seen in tr.png plots - Color coded (red: critical, orange: medium, yellow: slight) |
| `requirements.txt` | Python dependencies for `brick_status.py` |
| `red.csv` | CSV with `cell,broken_plates` - critical level|
| `orange.csv` | CSV with `cell,broken_plates` - medium level|
| `yellow.csv` | CSV with `cell,broken_plates` - low level|
| `repair.list` | FINAL OUTPUT: List of broken cells with their broken plates|
### 2) REPAIR
| File/Dir | Description |
|----------|-------------|
| `repair.list` | INPUT: List of broken cells with their broken plates|
| `src/` | Scripts from FEDRA for quality checks of tracking, mosaic, alignment. Copied in each working node. |
| `src/proc_repair.sh` | Actual repairment script  |
| `repair.sub` | The job to commit on condor for all the selected broken cells|
| `run_repair.sh` | Core job script for condor: untar-prepare-process(proc_repair.sh)-tar  |
| `tar_cells.sh` | Creates `.tar.gz` inputs from raw cells in EOS |
| `relink.sh` | Temporary script: restore broken links to raw data|

# Procedure
If you already know what to repair go to step 2.

## 1. Select what to repair

### 1a. Tracking plots for all cells
Prepare FEDRA
```
source /afs/cern.ch/user/s/snd2cern/public/enter_sndsw.sh
source /afs/cern.ch/user/s/snd2cern/public/fedraload.sh
```
Launch script 

`source check_t_all.sh <brick_cells_dir>`

e.g. `source check_t_all.sh /eos/experiment/sndlhc/emulsionData/emureco_CERN/RUN2/b000022/cells`

The plots will be saved in the current directory

### 1b. Brick status table 

Prepare venv
```
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```
Launch script

`python brick_status.py <brick_cells_dir>`

e.g. `python brick_status.py /eos/experiment/sndlhc/emulsionData/emureco_Napoli/RUN1/b000123/cells`

The script generates:
- A brick-wide quality heatmap: `b000XXX_cell_grid_sizes.png`
- Four CSV files categorizing cell quality: `white.csv`, `yellow.csv`, `orange.csv`, `red.csv`
![brick_status](b000022_cell_grid_sizes.png)


Inspect the table **together with tracking plots from previous step.**

Using the .csv files create a `cells.csv` for the cells you want to create. Should have 2 columns with this format:
cell,broken_plates
cell_110_110,p005
cell_120_40,p017

**But it is better to inspect them individually, with the table as a reference, while making your own list of the cells that are worth repairing.**

## 2. Repair with condor

#### 2a. Tar cells to repair with *tar_cells.sh*
Make a cells.csv with the cells you want to compress to later send to condor 
e.g.
```
    cell_110_120
    cell_110_130
    cell_110_140
```

Adjust *tar_cells.sh* input/output
e.g. 
```
brick="b000123"
tar_output_dir="/eos/experiment/sndlhc/users/<user>/emureco/condor_inputs_local"
source_base="/eos/experiment/sndlhc/emulsionData/emureco_Napoli/RUN1/${brick}/cells"
```

Launch
`source tar_cells.sh cells.csv`

Compressed cells ready to be input to condor machines in :
e.g. 
`tar_output_dir="/eos/experiment/sndlhc/users/<user>/emureco/condor_inputs_local"`

Adjust this as input to *run_repair.sh*
e.g.
`xrdcp -f root://eosuser.cern.ch//eos/experiment/sndlhc/users/<user>/emureco/condor_inputs_local/$tarfile .`

#### 2b. Create repair.list 
e.g. 
```
cell_110_110_b000123.tar.gz p005
cell_120_40_b000123.tar.gz p017
cell_140_160_b000123.tar.gz p038
cell_150_140_b000123.tar.gz p039
```

#### 2b. Inspect and submit repair.sub
`condor_submit repair.sub`
The repair sub requests from condor some disk space and RAM. Can be optimized, consider previous attempts with `condor_q -analyse`. Start with a single volume cell on your repair.list

