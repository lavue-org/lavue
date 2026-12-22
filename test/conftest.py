# Copyright (C) 2017  DESY, Notkestr. 85, D-22607 Hamburg
#
# lavue is an image viewing program for photon science imaging detectors.
# Its usual application is as a live viewer using hidra as data source.
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation in  version 2
# of the License.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor,
# Boston, MA  02110-1301, USA.
#
""" pytest configuration as test/__main__.py: one QApplication for all the
tests, created before the test modules and their widgets, and the test
modules of the available tango, h5py and h5cpp
"""

import os
import sys

import pytest

# the fake modules of hidra, asapo, PyTine and epics, registered as the
# modules before lavuelib imports them, as the test modules import them
# before lavuelib, whichever of them is imported first
from . import hidrafake, asapofake, pytinefake, epicsfake  # noqa: F401

# the Qt binding of lavue before pyqtgraph, which would choose its own
from lavuelib.qtuic import qt_api  # noqa: F401

try:
    from pyqtgraph import QtWidgets
except Exception:
    from pyqtgraph import QtGui as QtWidgets

try:
    try:
        import tango
    except ImportError:
        import PyTango as tango
    tango.Database()
    TANGO_AVAILABLE = True
except Exception:
    TANGO_AVAILABLE = False

try:
    __import__("h5py")
    H5PY_AVAILABLE = True
except ImportError:
    H5PY_AVAILABLE = False

try:
    __import__("pninexus.h5cpp")
    H5CPP_AVAILABLE = True
except ImportError:
    H5CPP_AVAILABLE = False

#: (:obj:`list` <:obj:`str`>) test modules of tango, h5py or h5cpp
TANGO_TESTS = [
    "LavueController_test.py", "GeneralTool_test.py",
    "SpecializedTool_test.py", "DiffractogramTool_test.py",
    "TangoAttrImageSource_test.py", "TangoFileImageSource_test.py",
    "ZMQStreamImageSource_test.py"]
H5PY_TESTS = [
    "H5PYWriter_test.py", "FileWriterH5PY_test.py",
    "ASAPOImageSourceH5PY_test.py", "HidraImageSourceH5PY_test.py"]
H5CPP_TESTS = [
    "H5CppWriter_test.py", "FileWriterH5Cpp_test.py",
    "CommandLineArgumentH5Cpp_test.py", "ASAPOImageSourceH5Cpp_test.py",
    "HidraImageSourceH5Cpp_test.py", "NXSFileImageSource_test.py"]

#: (:obj:`list` <:obj:`str`>) test modules not collected, as not imported
#: by test/__main__.py
collect_ignore = []
if not TANGO_AVAILABLE:
    collect_ignore += TANGO_TESTS
if not H5PY_AVAILABLE:
    collect_ignore += H5PY_TESTS
if not H5CPP_AVAILABLE:
    collect_ignore += H5CPP_TESTS
if not H5PY_AVAILABLE or not H5CPP_AVAILABLE:
    collect_ignore.append("FileWriterH5CppH5PY_test.py")

#: (:class:`QtWidgets.QApplication`) the application of the tests
APP = QtWidgets.QApplication.instance() or QtWidgets.QApplication([])


def pytest_configure(config):
    """ ignores the helper classes named Test*, with their constructors,
    which are not test classes

    :param config: pytest configuration
    :type config: :class:`pytest.Config`
    """
    config.addinivalue_line(
        "filterwarnings",
        "ignore:cannot collect test class:pytest.PytestCollectionWarning")


#: (:obj:`list` <:obj:`int`>) exit status of the tests
EXITSTATUS = [0]


def pytest_sessionfinish(session, exitstatus):
    """ stores the exit status of the tests

    :param session: pytest session
    :type session: :class:`pytest.Session`
    :param exitstatus: exit status of the tests
    :type exitstatus: :obj:`int`
    """
    EXITSTATUS[0] = int(exitstatus)


@pytest.hookimpl(trylast=True)
def pytest_unconfigure(config):
    """ exits with the status of the tests without the exit cleanup of PyQt,
    which destroys the QApplication after the Qt event dispatcher and
    crashes in ~QGuiApplication() (status 139), also with plain unittest;
    test/__main__.py avoids it by releasing its tests and application as
    local variables of main()

    :param config: pytest configuration
    :type config: :class:`pytest.Config`
    """
    sys.stdout.flush()
    sys.stderr.flush()
    os._exit(EXITSTATUS[0])


def pytest_collection_modifyitems(session, config, items):
    """ sets the application to the app variables of the test modules,
    as test/__main__.py does

    :param session: pytest session
    :type session: :class:`pytest.Session`
    :param config: pytest configuration
    :type config: :class:`pytest.Config`
    :param items: collected tests
    :type items: :obj:`list` <:class:`pytest.Item`>
    """
    for module in {getattr(item, "module", None) for item in items}:
        if module is not None and getattr(module, "app", 0) is None:
            module.app = APP
