#! /usr/bin/env python
# vim: tabstop=8 shiftwidth=8 expandtab
# $Id: setup.py,v 1.3 2012/03/05 04:54:01 nanard Exp $
#
# python script to build the libnatpmp module under unix

from setuptools import setup, Extension
from setuptools.command import build_ext
import subprocess
import os

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
EXT = [os.path.join(ROOT_DIR, 'libnatpmp.a')]

class make_then_build_ext(build_ext.build_ext):
      def run(self):
            subprocess.check_call([os.environ.get('MAKE', 'make'), '-C', ROOT_DIR, 'libnatpmp.a'])
            build_ext.build_ext.run(self)

setup(name="libnatpmp",
      version="1.0",
      author='Thomas BERNARD',
      author_email='miniupnp@free.fr',
      license=open(os.path.join(ROOT_DIR, 'LICENSE')).read(),
      description='NAT-PMP library',
      cmdclass={'build_ext': make_then_build_ext},
      ext_modules=[
        Extension(name="libnatpmp",
                  sources=["libnatpmpmodule.c"],
                  include_dirs=[os.path.join(ROOT_DIR, 'include')],
                  extra_objects=EXT,
                  define_macros=[('ENABLE_STRNATPMPERR', None)]
        )]
     )
