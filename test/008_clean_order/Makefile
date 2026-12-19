MODULE_NAME := clean_order
MODULE_SRCS := main.c
MODULE_SUB_MODULES := sub0 sub1
MODULE_PRE_CLN := pre_cln0 pre_cln1
MODULE_POST_CLN := post_cln0 post_cln1

.PHONY: pre_cln0 pre_cln1 post_cln0 post_cln1

pre_cln0 pre_cln1:
ifeq ($(VERIFY_CLN_ARTIFACTS),1)
	@[[ -f obj/$(SBS_FLAV)/clean_order && -f sub0/obj/$(SBS_FLAV)/sub0 && -f sub1/obj/$(SBS_FLAV)/sub1 ]]
	@sleep 0.02
	@[[ -f obj/$(SBS_FLAV)/clean_order && -f sub0/obj/$(SBS_FLAV)/sub0 && -f sub1/obj/$(SBS_FLAV)/sub1 ]]
endif
	@echo "pre_cln"

post_cln0 post_cln1:
	@[[ ! -e obj/$(SBS_FLAV)/clean_order && ! -e sub0/obj/$(SBS_FLAV)/sub0 && ! -e sub1/obj/$(SBS_FLAV)/sub1 ]]
	@echo "post_cln"

PROJ_ROOT := $(shell git rev-parse --show-toplevel)
include $(PROJ_ROOT)/module.inc.mk
