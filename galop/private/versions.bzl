"""SHA-256 checksums of galop release binaries, keyed by version and platform.

Every galop release publishes, for tag `<version>` (bare semver, no `v`):

    https://github.com/martianoff/galop/releases/download/<version>/galop-linux-amd64
    https://github.com/martianoff/galop/releases/download/<version>/galop-linux-arm64
    https://github.com/martianoff/galop/releases/download/<version>/galop-darwin-amd64
    https://github.com/martianoff/galop/releases/download/<version>/galop-darwin-arm64
    https://github.com/martianoff/galop/releases/download/<version>/galop-windows-amd64.exe
    https://github.com/martianoff/galop/releases/download/<version>/checksums-sha256.txt

To support a new galop release, copy the three hashes from its
checksums-sha256.txt into a new GALOP_VERSIONS entry, e.g.

    "0.1.0": {
        "darwin_arm64": "<sha256 of galop-darwin-arm64>",
        "linux_amd64": "<sha256 of galop-linux-amd64>",
        "windows_amd64": "<sha256 of galop-windows-amd64.exe>",
    },

and publish a rules_gala release. Until then consumers can pass the hashes
themselves with `galop.toolchain(version = ..., sha256 = {...})`.
"""

# Platform key -> release asset name and the exec constraints of its toolchain.
PLATFORMS = {
    "darwin_amd64": struct(
        asset = "galop-darwin-amd64",
        exec_compatible_with = ["@platforms//os:macos", "@platforms//cpu:x86_64"],
    ),
    "darwin_arm64": struct(
        asset = "galop-darwin-arm64",
        exec_compatible_with = ["@platforms//os:macos", "@platforms//cpu:arm64"],
    ),
    "linux_amd64": struct(
        asset = "galop-linux-amd64",
        exec_compatible_with = ["@platforms//os:linux", "@platforms//cpu:x86_64"],
    ),
    "linux_arm64": struct(
        asset = "galop-linux-arm64",
        exec_compatible_with = ["@platforms//os:linux", "@platforms//cpu:arm64"],
    ),
    "windows_amd64": struct(
        asset = "galop-windows-amd64.exe",
        exec_compatible_with = ["@platforms//os:windows", "@platforms//cpu:x86_64"],
    ),
}

DEFAULT_BASE_URL = "https://github.com/martianoff/galop/releases/download"

# version -> platform key -> sha256 (hex), copied from each release's checksums-sha256.txt.
GALOP_VERSIONS = {
    "0.1.0": {
        "darwin_arm64": "6ff95a23e22eae16d22eb70a2c354e26d55ae389c63fe9244ee2ae1f4c4b22be",
        "linux_amd64": "3f611410a7aa55cf762b9adba3fb7ce87e73724f98fbd499e09d0ba2e668f3e5",
        "windows_amd64": "70447a5472b94602006be4e5203c1fc57696185a006a7ade8701bc007c7d941d",
    },
    "0.2.0": {
        "darwin_arm64": "f446bf84f8b495fd85e14c34342d4821fd4e139d3e411b7314d938c1b41d4015",
        "linux_amd64": "b54a10a784fc2a27571377c0545dec704734544e3d31a3a9ed328ec108253d74",
        "windows_amd64": "5e58e4d68c7a3d0c5f17ba0fcb2af7f18e83952fa03d5fa34c8fbc9fa33d412f",
    },
    "0.2.1": {
        "darwin_arm64": "0f5d38d498cf3185906c4064432958f6b9028875d7c2f5edd41d65d6f84686ab",
        "linux_amd64": "321ad31e557731ed39105c09b5e10e70f251efd1b0fc521f47cc5c7a59415ad4",
        "windows_amd64": "3611b5281c1e3f75fc05164811af9ab4fbc236654f3d9be81b2ed6d6613d84e9",
    },
    "0.2.2": {
        "darwin_arm64": "3ff844c6b935f13f0655720a9efd9507f5b8fe3c9078172634af4de54318d313",
        "linux_amd64": "7b382f37047b8f55468fa019ee0d5b7f835df9e196a2c88e4b5cc37fe0c03475",
        "windows_amd64": "5fc9e9f1d44ee7e5ac760232c3c4ae1607623d842df4bdb4aac48be29ecd23de",
    },
    "0.2.3": {
        "darwin_amd64": "323209ddd47668954f345cd2fe3abb526dff625fa060bf52a93bdf48120633a4",
        "darwin_arm64": "42f3b97adc5a9d7a48b8008842799d917266f47ef67cc1303ed75640f3593c78",
        "linux_amd64": "c7cc5c000b1d31c9e8cb3d6680b48d020fcb7b7b089278d160142a3b5f7662b4",
        "linux_arm64": "b1f8e849e8b15d746b558a029d5c1357d7640c199944e2b971ebef826602377b",
        "windows_amd64": "5de4c6e1d97f88467a1a738aa601d719bac2ed744a523fad0e0dee41726508db",
    },
    "0.2.4": {
        "darwin_amd64": "1a8294168f7e6e21d1e27284e1c07b754cc6145c8ecf14236e1ed78bf8ba60df",
        "darwin_arm64": "244c5a2827cee4b177f007df7d4a4693e65ece933e4beb144c9ba7f39ebeb65b",
        "linux_amd64": "557d041e23fc1d09c223edd11a983e6a8aad11ee8b8972db7c4e3bf6214490ec",
        "linux_arm64": "43e2e4e9fe50b845d64cd9c42ca89e4109391a4ffc157384e454aeb07940b90e",
        "windows_amd64": "11d69b0fc8a86038c8e61cbcd63f99d15db86ca2ceaf4ed9d0bb215a77cb13b4",
    },
    "0.2.5": {
        "darwin_amd64": "f38c7be8d4c97f466beb1c5317b3c2ed41a7fc92b65159d66595b7e1b7596a9b",
        "darwin_arm64": "6e4866089fa343e15361942b8255b2b95fd4ee98808f647fcb8498c0c2c929cf",
        "linux_amd64": "6fe2572367bdef4a5c0e7143936ebfb822e34f1dc7b2295964682aa6fbd49c8e",
        "linux_arm64": "5e01fbc51948efb3d0055f605aa51aca0a7b7fe9c0bd84805b1bae825c3e28b1",
        "windows_amd64": "a6e089d1229ee39fcf5d167836ff62da9b04970057543884d0fafb10f4977918",
    },
    "0.3.0": {
        "darwin_amd64": "6e60da3216defb2ab154cf4bd71c31ad58b154cf53d319006595071fa0081d03",
        "darwin_arm64": "2945f88529f99f183873eae766d6d3525de899a41465e3fcff4da62138b0de31",
        "linux_amd64": "66b1af3fe642b40cac188a120a13b852b833355c32537b5f9905d5fa161423c6",
        "linux_arm64": "9dd064deda045366bbf9a5f96fcdd714044f5d543f3f4f2fb912c77bdfcf875a",
        "windows_amd64": "a0693f7967beefc65d03927f8861b7232ad870658d8565f3987ae3e4129a80a5",
    },
    "0.3.1": {
        "darwin_amd64": "804324a68b11249f4c71bf55079fbcf2396b81c067c111475386ec77d82d4811",
        "darwin_arm64": "6e03cb81b86a45b89568abc3d9f5983e9759d6a93353fbbacbf339d24a264c65",
        "linux_amd64": "e167541665db3487f288ea4aafe9de7802e387d6878535e944099c2652485693",
        "linux_arm64": "e24c1de753205cf59e22761c15bd9a2d78efb24794f4d19e0d4cf497f30cc035",
        "windows_amd64": "841dd52d32e467d266b2bec420f1af7f00d7b071b685fe9afbb3b3180bef7fb3",
    },
    "0.3.2": {
        "darwin_amd64": "11954c411136f1f77951fc1edea2cbc7d3961d397db607b2e01c767dc0d3a221",
        "darwin_arm64": "b8aaf80b3edbbe4533965a21bc67c69b2de7193c5582855de48c93f98d9072ff",
        "linux_amd64": "dfd8321606ec8c2ff9764b693a8c41c192163599c25ef6b96a1406dfca40901e",
        "linux_arm64": "a4b66be0bfa415b7320683f29da36ed490b3286d28b666c01f52ffddc69242d2",
        "windows_amd64": "33201e62ab440f21f6a5a5c0c530a2cdc1e44fd8ea5d11ed6529364589dcb914",
    },
    "0.3.3": {
        "darwin_amd64": "e015fc588db89a9186954d0a45b634a3a0ef91a92f6ca57b96a101beeb8310bc",
        "darwin_arm64": "dcfebd02424df4f82e84a90b979ad0abee852944d7cdff2262df13aa17f3ad87",
        "linux_amd64": "efe9bf9eede8d9dad9f340cc253eedf930fe22e3a3bd63486b25d3330417462c",
        "linux_arm64": "bfbfdbcdb586c9883335f9e55234a6532fa994423eb8557c9f53505a3fe10ae7",
        "windows_amd64": "97ff9a28e3c8277f32195f542acfa17c2d0dda0abb9ca9d05e0b5251c5164023",
    },
    "0.14.0": {
        "darwin_amd64": "815a26078c7fdd792c0f7b2a36410a2d68d7905aa495486ec9b48c453ab03168",
        "darwin_arm64": "ca00a38131306baba7400eb3badf85191e4da51ee53736f2d7d27d452b325550",
        "linux_amd64": "ee07197c5cd055bc5bbbdefe92d6f13b200715a35b206da24dbe669cc9e90518",
        "linux_arm64": "26f4530c3b4f94d42898c30178789854f604f4430d6cc40508645cc68276475d",
        "windows_amd64": "f95146a8a7af005d8a8936bbfa0b296e3fcb2d69d59463a888f48694633763d4",
    },
    "0.15.0": {
        "darwin_amd64": "67a961eab5cbf61c4f3660a47686bb5e71614122b92d95631bbcc8dc013701c8",
        "darwin_arm64": "6ce5f7203ff857415c9acfe3e2b31c0c2127c7f635b948c379e20ba62120cdcd",
        "linux_amd64": "bc42525847a69e55d0a8b82dfad733814b24a2d47e7ead3fae712e41cd665ffe",
        "linux_arm64": "47a3f7c8226c856df2b2929e161695cb24c050068dad29922ddc10f6682bf26a",
        "windows_amd64": "cbda1bbcaa8c014d514c914f59b1d17defb37f4f670221a6dcb131abbe28e71e",
    },
    "0.16.0": {
        "darwin_amd64": "30574dfeff29cf326b47fb9187865b2f6de34a0a9644b3619ca6979a19ac121f",
        "darwin_arm64": "3bff8a334fd64c3f9ee027714cc5417e45d549464187d83357015dda109c21c5",
        "linux_amd64": "ee3f480bcf84165ef9bb41c0a4b7e586fc3608d9c6a87af754dd532d81532469",
        "linux_arm64": "1625e33aabe7f74511a499067b5628f07fc53fb86606b416da6fd88bad84fa8f",
        "windows_amd64": "1369971e0b928d4e1bca8c5aa3f6944556bd3e0ff8732d98ce5356731ee2236f",
    },
    "0.17.0": {
        "darwin_amd64": "f45da44a17eb1a5f58b9f4a56003398315fbfa52f0594bc948b76beb4c0175d1",
        "darwin_arm64": "c21673c3d9dddfb4e086c77c205d1cc5a2472b5f37b3877ae177c84056ae9782",
        "linux_amd64": "472d5d04838bf988fcfa1c8d1387825b42d03de36156dbbec2ab4447772dd295",
        "linux_arm64": "0d4e231b5d54f54eba0740d311e9dd158d6bfa3f1d7d6edb902ecea5a3daef33",
        "windows_amd64": "9e41c4f0bd7c919f96e44d806c0099cc7aed5af9fa2d9cd7175654158a292216",
    },
    "0.18.0": {
        "darwin_amd64": "58a29fec9089ba1d53b7d53f1a2903df4d57a7fc063f4a32c0723ce1777cb7e5",
        "darwin_arm64": "140e144d0e9330a703bba582b9b4d1dfa963a4f7e19e27c315d464621645bb88",
        "linux_amd64": "b4bd75e3f73d0a2a062e765ffafaf1bff25edec561a2ab6d456321e4a04c8be0",
        "linux_arm64": "94ab0d800e828f4d3354bcd86b913b2700d8b332f12326ceb260ea352ae33e21",
        "windows_amd64": "a48d4b844dda2dd5d3438da958313efd729d62ed19d935bbb46fe01de72bb423",
    },
    "0.19.0": {
        "darwin_amd64": "e7f2ca9405f301fbb485aec3cb9f885e35a0e5e4e6993687ec7e6bd23da0f591",
        "darwin_arm64": "93869385f2e6b37a58afa85e0ccfcba7c4f721fc898de9fc2a9ef2598bed0d00",
        "linux_amd64": "71db1034bd82cc3c5896127dee4f0dcd09e0e6a54c7ab915bcf0f13c9054c3b7",
        "linux_arm64": "defc8c09d26871dc2900823b6f80653b5640f5ee399d53501e9fedfc8ffabfc1",
        "windows_amd64": "ce40c7a84382e1cadef6486996cf6b7e3d841a0b8b62d9843948a759018aa926",
    },
    "1.0.0": {
        "darwin_amd64": "9e487e519f56cca1e1f688cc82afd87a1001f0890a46883e248c7791d5dbd8cf",
        "darwin_arm64": "9e73b6455b05e90a980c5d82629889d660750f68279e0e26c12f0aa9f8950ebb",
        "linux_amd64": "1903fd5fb47e989d4d6128f68c918fbd0c22325e50150c9cdcadd5c790c0895a",
        "linux_arm64": "2692204aa9531fb93b120fe7fb0e3e99fe6a2c31a3fbf264cfe36e2a0802b35b",
        "windows_amd64": "da859c3eb8f964cecbb5f4d78f3960478a128c4b47b2a1e7aaf7ca4cf3528a43",
    },
    "1.0.1": {
        "darwin_amd64": "02ac1f798fef0fe63158feab7a4aea0bc53ace406becfa6a62f8b9c81ee89beb",
        "darwin_arm64": "9307e471fe3034108fceeb7007173c537cdceb3fafb6cd387361748a4b2ae35f",
        "linux_amd64": "26948fed60d84b40b212b8d9242c322303b4c2ec18ce91e9ac22a44cee06e82c",
        "linux_arm64": "dea7b2fa7c56e75d60f8a97a2f4eaa01b27ac3bbff0b5ed35ac0873a250282ca",
        "windows_amd64": "db01f2bb944f0d406f2291b6342e7d7fcb20ea55fd3d97d2623fbb36560477d7",
    },
    "1.0.2": {
        "darwin_amd64": "5f364ce6c99d6ea6e528a4d01a206431ec42147b76c8b99e0ed66898faf14f6a",
        "darwin_arm64": "b7a849be89df88152a7468d5180ef5e66b17e766ce94bb333c3cbecfe54100f5",
        "linux_amd64": "1a50c07b1e0a9055d50852228911af32bcd849d2b29a91d132e567ac39449edc",
        "linux_arm64": "47fe9bad1ac43fd79b25ac9a0ab5a999cd0ce9ff9f6e0b544c5a0db51171c039",
        "windows_amd64": "22745a4289af5eb9894320024db6282d71e606881891462895b1a1c3ed4a483e",
    },
    "1.0.3": {
        "darwin_amd64": "de1a3850aa80c1eccb38c35fe06a0a9d2297f49e18c3cb84ec4f7743cb93e449",
        "darwin_arm64": "55539b9cf3eb660a38735482bbc79e489051112e56abc4b267d5d2e2d0c19e1b",
        "linux_amd64": "45dd93359b60581c848ce5ea38721524b16ed114b899732c7d3837eb5a7c5b8f",
        "linux_arm64": "4dee839000175ff5f734ba125173113c0c59d571fb0d9259459fe9ec2fa2b93e",
        "windows_amd64": "1a45761ffedeb85c3a8ed2f01369403e59a7ff2a0103abf522da479da494c345",
    },
    "1.0.4": {
        "darwin_amd64": "25c66576fac7c8e91c83053a93b1429eb1b2198d25d4a25771ee17c37780bc60",
        "darwin_arm64": "1b7ef9df2ff30fe317cce7cfe49c8c0e8b651e426f4b0dc74e1cd53cda0c116c",
        "linux_amd64": "0fe774da6b39410a8beddd58bac16d3c43fb393858ea7bda2d171b53d1c540a4",
        "linux_arm64": "d4455d7c73a1f459358cedec7b1dfe109bb063f4f411d7dec0a19d1084eb33c6",
        "windows_amd64": "64cbcb09a383a6ed5f1102934a6fa70de956815623ded445045fc854b6eb2dc6",
    },
}
