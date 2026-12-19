#!/usr/bin/env bash

set -e

find . -type d -name obj -exec rm -rf {} +
find . -type d -name lib -exec rm -rf {} +
