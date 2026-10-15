#!/bin/bash

echo "Running All Test except pll"
pytest -v chip_top_tb.py --test caravel_hkspi
echo ""
pytest -v chip_top_tb.py --test caravel_uart
echo ""
pytest -v chip_top_tb.py --test caravel_pass_thru
echo ""
pytest -v chip_top_tb.py --test caravel_usb
echo ""
pytest -v chip_top_tb.py --test caravel_ztimer
echo ""
pytest -v chip_top_tb.py --test jtag
echo "" 
