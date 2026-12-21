# SPDX-License-Identifier: GPL-3.0-or-later
"""Tests for gpu_floor.py: run with  python3 -I scripts/poco-x5/test_gpu_floor.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gpu_floor  # noqa: E402

TURNIP = ("reims-vgpu: Turnip Adreno (TM) 619: the device is below the runtime's floor: "
          "it lacks VkPhysicalDeviceVulkan11Features.storageBuffer16BitAccess")
QCOM = ("reims-vgpu: Adreno (TM) 619: the device is below the runtime's floor: it lacks "
        "VkPhysicalDeviceFeatures.shaderInt64; VkPhysicalDeviceVulkan12Features.timelineSemaphore; "
        "maxPerStageDescriptorUpdateAfterBindSamplers 0, below 24000")
REFUSAL = ("2026-12-17T18:18:33.480291Z reims-vgpu: MTLCreateSystemDefaultDevice: metal2vulkan-runtime "
           "refused it (Turnip Adreno (TM) 619: the device is below the runtime's floor: it lacks "
           "VkPhysicalDeviceVulkan11Features.storageBuffer16BitAccess); refused (rt-refused-no-device)")


class ParseTest(unittest.TestCase):
    def test_turnip_lacks_one_feature(self):
        self.assertEqual(gpu_floor.parse([TURNIP]),
                         {"Turnip Adreno (TM) 619": ["VkPhysicalDeviceVulkan11Features.storageBuffer16BitAccess"]})

    def test_qualcomm_lists_features_and_limits(self):
        got = gpu_floor.parse([QCOM])["Adreno (TM) 619"]
        self.assertEqual(got, ["VkPhysicalDeviceFeatures.shaderInt64",
                               "VkPhysicalDeviceVulkan12Features.timelineSemaphore",
                               "maxPerStageDescriptorUpdateAfterBindSamplers 0, below 24000"])

    def test_refusal_line_is_not_counted_twice(self):
        self.assertEqual(gpu_floor.parse([TURNIP, REFUSAL]),
                         {"Turnip Adreno (TM) 619": ["VkPhysicalDeviceVulkan11Features.storageBuffer16BitAccess"]})

    def test_same_driver_keeps_the_last_report(self):
        newer = "reims-vgpu: Turnip Adreno (TM) 619: the device is below the runtime's floor: it lacks X"
        self.assertEqual(gpu_floor.parse([TURNIP, newer]), {"Turnip Adreno (TM) 619": ["X"]})

    def test_accepted_device_reports_nothing(self):
        self.assertEqual(gpu_floor.parse(["gpu-host: Vulkan through the 1.3 adapter"]), {})


class VerdictTest(unittest.TestCase):
    def test_closest_is_the_driver_missing_fewest(self):
        self.assertEqual(gpu_floor.closest({"A": ["x", "y"], "B": ["z"]}), ("B", ["z"]))

    def test_none_when_empty(self):
        self.assertIsNone(gpu_floor.closest({}))


if __name__ == "__main__":
    unittest.main()
