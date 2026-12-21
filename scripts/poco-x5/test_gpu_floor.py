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


QCOM_13 = "reims-vgpu: Adreno (TM) 619: the device is below the runtime's floor: it lacks Vulkan 1.1.128, below 1.3"
DRIVER = ("libidroid_vulkan: the driver /data/app/~~x==/dev.idroid.panel-y==/lib/arm64/"
          "libvulkan_freedreno.so")
# v0.11.0 on the Poco: the system driver is refused, then Turnip is taken.
V011 = [QCOM_13, "gpu-host: no graphics device (status 5)",
        "gpu-host: Vulkan through the driver in /data/app/~~x==/dev.idroid.panel-y==/lib/arm64/",
        DRIVER, "gpu-host: the CPU placement: none", "gpu-host: listening on @dev.idroid.panel.gpu"]
# 2026-12-17: every driver refused, the 1.3 adapter last.
OLD = [QCOM_13, "gpu-host: no graphics device (status 5)", DRIVER, TURNIP,
       "gpu-host: no graphics device (status 5)", "gpu-host: Vulkan through the 1.3 adapter", QCOM,
       "gpu-host: no graphics device (status 5)"]


class AcceptedTest(unittest.TestCase):
    def test_turnip_taken_after_the_system_driver_is_refused(self):
        self.assertEqual(gpu_floor.accepted(V011), "Turnip (libvulkan_freedreno.so)")

    def test_none_when_every_driver_is_refused(self):
        self.assertIsNone(gpu_floor.accepted(OLD))

    def test_system_driver_taken_at_once(self):
        self.assertEqual(gpu_floor.accepted(["gpu-host: listening on @dev.idroid.panel.gpu"]), "system driver")

    def test_the_adapter_is_named(self):
        self.assertEqual(gpu_floor.accepted(["gpu-host: Vulkan through the 1.3 adapter",
                                             "gpu-host: listening on @x"]), "1.3 adapter")

    def test_main_exits_0_when_a_driver_is_taken(self):
        import tempfile
        with tempfile.NamedTemporaryFile("w", suffix=".log", delete=False) as f:
            f.write("\n".join(V011) + "\n")
        try:
            self.assertEqual(gpu_floor.main(["gpu_floor.py", f.name]), 0)
        finally:
            os.unlink(f.name)


class AdapterTest(unittest.TestCase):
    def test_the_adapter_and_the_system_driver_are_kept_apart(self):
        got = gpu_floor.parse(OLD)
        self.assertEqual(sorted(got), ["Adreno (TM) 619", "Adreno (TM) 619 (1.3 adapter)", "Turnip Adreno (TM) 619"])
        self.assertEqual(got["Adreno (TM) 619"], ["Vulkan 1.1.128, below 1.3"])
        self.assertEqual(len(got["Adreno (TM) 619 (1.3 adapter)"]), 3)


class VerdictTest(unittest.TestCase):
    def test_closest_is_the_driver_missing_fewest(self):
        self.assertEqual(gpu_floor.closest({"A": ["x", "y"], "B": ["z"]}), ("B", ["z"]))

    def test_none_when_empty(self):
        self.assertIsNone(gpu_floor.closest({}))


if __name__ == "__main__":
    unittest.main()
