# SPDX-FileCopyrightText: Johannes Meyer zum Alten Borgloh
# SPDX-License-Identifier: BSD-3-Clause
#
# Builds simg2img for droid-hal-udon-tools with -std=gnu++17 (Android 16 libsparse).

SIMG2IMG_SOURCES ?= $(error SIMG2IMG_SOURCES is not set; droid-hal-device.inc passes it)

CXXFLAGS += -std=gnu++17
CPPFLAGS += -Iinclude -I../../libbase/include
LDLIBS += -lz

SIMG2IMG_OBJS := $(patsubst %.cpp,%.o,$(patsubst %.c,%.o,$(SIMG2IMG_SOURCES)))

all: simg2img

simg2img: $(SIMG2IMG_OBJS)
	$(CXX) $(CXXFLAGS) $(LDFLAGS) -o $@ $^ $(LDLIBS)

clean:
	rm -f $(SIMG2IMG_OBJS) simg2img

.PHONY: all clean
