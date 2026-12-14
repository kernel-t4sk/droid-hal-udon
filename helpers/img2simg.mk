# SPDX-FileCopyrightText: Johannes Meyer zum Alten Borgloh
# SPDX-License-Identifier: BSD-3-Clause
#
# Builds img2simg for droid-hal-udon-tools with -std=gnu++17 (Android 16 libsparse).

IMG2SIMG_SOURCES ?= $(error IMG2SIMG_SOURCES is not set; droid-hal-device.inc passes it)

CXXFLAGS += -std=gnu++17
CPPFLAGS += -Iinclude -I../../libbase/include
LDLIBS += -lz

IMG2SIMG_OBJS := $(patsubst %.cpp,%.o,$(patsubst %.c,%.o,$(IMG2SIMG_SOURCES)))

all: img2simg

img2simg: $(IMG2SIMG_OBJS)
	$(CXX) $(CXXFLAGS) $(LDFLAGS) -o $@ $^ $(LDLIBS)

clean:
	rm -f $(IMG2SIMG_OBJS) img2simg

.PHONY: all clean
