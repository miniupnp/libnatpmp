# $Id: Makefile,v 1.19 2012/08/21 17:24:07 nanard Exp $
# This Makefile is designed for use with GNU make
# libnatpmp
# (c) 2007-2018 Thomas Bernard
# http://free.fr

OS = $(shell $(CC) -dumpmachine)
CC ?= gcc
ARCH = $(OS)
VERSION = $(shell cat VERSION)
INSTALL ?= $(shell which install)

ifneq (, $(findstring darwin, $(OS)))
JARSUFFIX=mac
LIBTOOL ?= $(shell which libtool)
else
ifneq (, $(findstring linux, $(OS)))
JARSUFFIX=linux
else
ifneq (, $(findstring mingw, $(OS))$(findstring cygwin, $(OS))$(findstring msys, $(OS)))
JARSUFFIX=win32
endif
endif
endif

# APIVERSION is used in soname
APIVERSION = 1
#LDFLAGS = -Wl,--no-undefined
CFLAGS ?= -Os
#CFLAGS = -g -O0
CFLAGS += -fPIC
CFLAGS += -Wall
CFLAGS += -Wextra
override CFLAGS += -DENABLE_STRNATPMPERR -Iinclude -Isrc

LIBOBJS = src/natpmp.o src/getgateway.o

OBJS = $(LIBOBJS) tests/testgetgateway.o src/natpmpc.o java/src/main/c/natpmp-jni.o

STATICLIB = libnatpmp.a
ifneq (, $(findstring darwin, $(OS)))
  SHAREDLIB = libnatpmp.dylib
  JNISHAREDLIB = libjninatpmp.jnilib
  SONAME = $(basename $(SHAREDLIB)).$(APIVERSION).dylib
  CFLAGS := -DMACOSX -D_DARWIN_C_SOURCE $(CFLAGS) -I/System/Library/Frameworks/JavaVM.framework/Headers
  SONAMEFLAGS=-Wl,-install_name,$(JNISHAREDLIB) -framework JavaVM
else
ifneq (, $(findstring mingw, $(OS))$(findstring cygwin, $(OS))$(findstring msys, $(OS)))
  SHAREDLIB = natpmp.dll
  JNISHAREDLIB = jninatpmp.dll
  CC = i686-w64-mingw32-gcc
  LDLIBS += -lws2_32 -lIphlpapi
  LDFLAGS += -Wl,--no-undefined -Wl,--enable-runtime-pseudo-reloc
  #LDFLAGS += --Wl,kill-at
  LIBOBJS += src/wingettimeofday.o
else
  SHAREDLIB = libnatpmp.so
  JNISHAREDLIB = libjninatpmp.so
  SONAME = $(SHAREDLIB).$(APIVERSION)
  SONAMEFLAGS=-Wl,-soname,$(JNISHAREDLIB)
endif
endif

HEADERS = include/libnatpmp/natpmp.h include/libnatpmp/natpmp_declspec.h

EXECUTABLES = testgetgateway natpmpc-shared natpmpc-static

LIBDIR ?= lib

INSTALLPREFIX ?= $(PREFIX)/usr
INSTALLDIRINC = $(INSTALLPREFIX)/include

INSTALLDIRLIB = $(INSTALLPREFIX)/$(LIBDIR)
ifneq (, $(findstring x86_64, $(ARCH)))
INSTALLDIRLIB = $(INSTALLPREFIX)/lib64
endif

INSTALLDIRBIN = $(INSTALLPREFIX)/bin
PKGCONFIGDIR  = $(INSTALLDIRLIB)/pkgconfig

JAVA ?= java
JAVAC ?= javac
JAVA_MAIN_SRC = java/src/main/java
JAVA_TEST_SRC = java/src/test/java
JAVA_BUILD_DIR = build/java
JAVAPACKAGE = fr/free/miniupnp/libnatpmp
JAVASOURCES = $(wildcard $(JAVA_MAIN_SRC)/$(JAVAPACKAGE)/*.java)
JAVACLASSES = $(addprefix $(JAVA_BUILD_DIR)/$(JAVAPACKAGE)/, NatPmp.class NatPmpResponse.class LibraryExtractor.class URLUtils.class)
JNIHEADERS = fr_free_miniupnp_libnatpmp_NatPmp.h

.PHONY: all clean depend install cleaninstall installpythonmodule jar jnitest

all: $(STATICLIB) $(SHAREDLIB) $(EXECUTABLES)

pythonmodule: $(STATICLIB) python/libnatpmpmodule.c python/setup.py
	cd python && MAKE=$(MAKE) python3 setup.py build
	touch $@

installpythonmodule: pythonmodule
	cd python && MAKE=$(MAKE) python3 setup.py install

clean:
	$(RM) $(OBJS) $(EXECUTABLES) $(STATICLIB) $(SHAREDLIB) $(JNISHAREDLIB)
	$(RM) pythonmodule
	$(RM) natpmp.pc
	$(RM) -r build/ dist/ libraries/
	$(RM) $(JNIHEADERS)
	$(RM) -r python/build/ python/dist/

distclean: clean
	$(RM) *.jar out.errors.txt

depend:
	makedepend -f$(MAKEFILE_LIST) -Y $(OBJS:.o=.c) 2>/dev/null

install: $(HEADERS) $(STATICLIB) $(SHAREDLIB) natpmpc-shared natpmp.pc
	$(INSTALL) -d $(INSTALLDIRINC)/libnatpmp
	$(INSTALL) -m 644 $(HEADERS) $(INSTALLDIRINC)/libnatpmp
	$(INSTALL) -d $(INSTALLDIRLIB)
	$(INSTALL) -m 644 $(STATICLIB) $(INSTALLDIRLIB)
	$(INSTALL) -m 644 $(SHAREDLIB) $(INSTALLDIRLIB)/$(SONAME)
	$(INSTALL) -d $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 natpmp.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(INSTALLDIRBIN)
	$(INSTALL) -m 755 natpmpc-shared $(INSTALLDIRBIN)/natpmpc
	ln -s -f $(SONAME) $(INSTALLDIRLIB)/$(SHAREDLIB)

$(JNIHEADERS) $(JAVACLASSES): $(JAVASOURCES)
	mkdir -p $(JAVA_BUILD_DIR)
	$(JAVAC) -h . -d $(JAVA_BUILD_DIR) $(JAVASOURCES)

$(JAVA_BUILD_DIR)/$(JAVAPACKAGE)/JavaTest.class: $(JAVA_TEST_SRC)/$(JAVAPACKAGE)/JavaTest.java $(JAVACLASSES)
	$(JAVAC) -cp $(JAVA_BUILD_DIR) -d $(JAVA_BUILD_DIR) $<

$(JNISHAREDLIB): $(JNIHEADERS) $(JAVACLASSES) $(LIBOBJS)
ifeq (,$(JAVA_HOME))
	@echo "Check your JAVA_HOME environement variable" && false
endif
ifneq (, $(findstring mingw, $(OS))$(findstring cygwin, $(OS))$(findstring msys, $(OS)))
	$(CC) -m32 -D_JNI_Implementation_ -Wl,--kill-at \
	-I"$(JAVA_HOME)/include" -I"$(JAVA_HOME)/include/win32" -Iinclude -I. \
	java/src/main/c/natpmp-jni.c -shared \
	-o $(JNISHAREDLIB) -L. -lnatpmp -lws2_32 -lIphlpapi
else
	$(CC) $(CFLAGS) -c -I"$(JAVA_HOME)/include" -I"$(JAVA_HOME)/include/linux" java/src/main/c/natpmp-jni.c -o java/src/main/c/natpmp-jni.o
ifneq (, $(findstring darwin, $(OS)))
	$(CC) $(CFLAGS) -c -I"$(JAVA_HOME)/include" -I"$(JAVA_HOME)/include/darwin" java/src/main/c/natpmp-jni.c -o java/src/main/c/natpmp-jni.o
	$(CC) $(LDFLAGS) -o $(JNISHAREDLIB) -dynamiclib $(SONAMEFLAGS) java/src/main/c/natpmp-jni.o -lc $(LIBOBJS)
else
	$(CC) $(CFLAGS) -c -I"$(JAVA_HOME)/include" -I"$(JAVA_HOME)/include/linux" java/src/main/c/natpmp-jni.c -o java/src/main/c/natpmp-jni.o
	$(CC) $(LDFLAGS) -o $(JNISHAREDLIB) -shared $(SONAMEFLAGS) java/src/main/c/natpmp-jni.o -lc $(LIBOBJS)
endif
endif

jar: $(JNISHAREDLIB)
	find $(JAVA_BUILD_DIR)/fr -name '*.class' -print > classes.list
	$(eval JNISHAREDLIBPATH := $(shell $(JAVA) -cp $(JAVA_BUILD_DIR) fr.free.miniupnp.libnatpmp.LibraryExtractor))
	mkdir -p libraries/$(JNISHAREDLIBPATH)
	mv $(JNISHAREDLIB) libraries/$(JNISHAREDLIBPATH)/$(JNISHAREDLIB)
	$(RM) natpmp_$(JARSUFFIX).jar
	jar cf natpmp_$(JARSUFFIX).jar -C $(JAVA_BUILD_DIR) fr libraries/$(JNISHAREDLIBPATH)/$(JNISHAREDLIB)
	$(RM) classes.list

jnitest: $(JNISHAREDLIB) $(JAVA_BUILD_DIR)/$(JAVAPACKAGE)/JavaTest.class
	$(JAVA) -Djna.nosys=true -Djava.library.path=. -cp $(JAVA_BUILD_DIR) fr.free.miniupnp.libnatpmp.JavaTest

mvn_install:
	mvn install:install-file -Dfile=natpmp_$(JARSUFFIX).jar \
	 -DgroupId=com.github \
	 -DartifactId=natpmp \
	 -Dversion=$(VERSION) \
	 -Dpackaging=jar \
	 -Dclassifier=$(JARSUFFIX) \
	 -DgeneratePom=true \
	 -DcreateChecksum=true

cleaninstall:
	$(RM) -r $(INSTALLDIRINC)/libnatpmp
	$(RM) $(INSTALLDIRLIB)/$(SONAME)
	$(RM) $(INSTALLDIRLIB)/$(SHAREDLIB)
	$(RM) $(INSTALLDIRLIB)/$(STATICLIB)
	$(RM) $(DESTDIR)$(PKGCONFIGDIR)/natpmp.pc

natpmp.pc: VERSION
	$(RM) $@
	echo "prefix=$(INSTALLPREFIX)" >> $@
	echo "exec_prefix=\$${prefix}" >> $@
	echo "libdir=\$${exec_prefix}/$(LIBDIR)" >> $@
	echo "includedir=\$${prefix}/include" >> $@
	echo "" >> $@
	echo "Name: libnatpmp" >> $@
	echo "Description: NAT-PMP client library" >> $@
	echo "Version: $(VERSION)" >> $@
	echo "Libs: -L\$${libdir} -lnatpmp" >> $@
	echo "Cflags: -I\$${includedir}" >> $@

tests/testgetgateway.o: tests/testgetgateway.c src/getgateway.h include/libnatpmp/natpmp_declspec.h
	$(CC) $(CFLAGS) -c $< -o $@

testgetgateway: tests/testgetgateway.o src/getgateway.o
	$(CC) $(LDFLAGS) -o $@ $^ $(LDLIBS)

natpmpc-static: src/natpmpc.o $(STATICLIB)
	$(CC) $(LDFLAGS) -o $@ $^ $(LDLIBS)

natpmpc-shared: src/natpmpc.o $(SHAREDLIB)
	$(CC) $(LDFLAGS) -o $@ $^ $(LDLIBS)

$(STATICLIB): $(LIBOBJS)
ifneq (, $(findstring darwin, $(OS)))
	$(LIBTOOL) -static -o $@ $?
else
	$(AR) crs $@ $?
endif

$(SHAREDLIB): $(LIBOBJS)
ifneq (, $(findstring darwin, $(OS)))
	$(CC) -dynamiclib $(LDFLAGS) -Wl,-install_name,$(INSTALLDIRLIB)/$(SONAME) -o $@ $^ $(LDLIBS)
else
	$(CC) -shared $(LDFLAGS) -Wl,-soname,$(SONAME) -o $@ $^ $(LDLIBS)
endif

# DO NOT DELETE

src/natpmp.o: include/libnatpmp/natpmp.h src/getgateway.h include/libnatpmp/natpmp_declspec.h
src/getgateway.o: src/getgateway.h include/libnatpmp/natpmp_declspec.h
tests/testgetgateway.o: src/getgateway.h include/libnatpmp/natpmp_declspec.h
src/natpmpc.o: include/libnatpmp/natpmp.h
