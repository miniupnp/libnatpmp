#! /usr/bin/env python
# $Id: setupmingw32.py,v 1.3 2012/03/05 04:54:01 nanard Exp $
# python script to build the miniupnpc module under windows
#
from distutils.core import setup, Extension
from distutils import sysconfig
import os

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))

sysconfig.get_config_vars()["OPT"] = ''
sysconfig.get_config_vars()["CFLAGS"] = ''
setup(name="libnatpmp", version="1.0",
      ext_modules=[
        Extension(name="libnatpmp",
                  sources=["libnatpmpmodule.c"],
                  include_dirs=[os.path.join(ROOT_DIR, 'include')],
                  libraries=["ws2_32"],
                  extra_objects=[os.path.join(ROOT_DIR, 'libnatpmp.a')],
                  define_macros=[('ENABLE_STRNATPMPERR', None)]
        )]
     )
