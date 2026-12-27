//
//  BirdName.swift
//  birdo
//
//  Shortens common names for places too small to show them whole. Names come
//  from the server in the language it is set to. English puts the kind of bird
//  last, but others often put it first ("Mésange charbonnière"), so leading
//  words go only when the last one is a known English kind.
//

import Foundation

nonisolated enum BirdName {
    /// The name in at most `limit` characters. An English name loses as few
    /// leading words as it takes: "White-throated Sparrow" becomes "Sparrow".
    /// Its last word always stays, even when it is too long. Any other name is
    /// cut off at the end.
    static func fitting(_ name: String, limit: Int) -> String {
        guard name.count > limit else { return name }
        guard kind(of: name) != nil else {
            return name.prefix(max(limit - 1, 0)).trimmingCharacters(in: .whitespaces) + "…"
        }
        var words = name.split(separator: " ")
        while words.count > 1, words.joined(separator: " ").count > limit {
            words.removeFirst()
        }
        return words.joined(separator: " ")
    }

    /// Last word of an English name, such as "Sparrow", or nil when the name
    /// does not end in a known kind of bird.
    static func kind(of name: String) -> String? {
        guard let last = name.split(separator: " ").last,
              englishKinds.contains(last.lowercased().replacingOccurrences(of: "’", with: "'"))
        else { return nil }
        return String(last)
    }

    /// Last words of English names in North America, Europe, and Australia,
    /// with the frogs, insects, and mammals BirdNET also reports. A kind
    /// missing here only means that its name is cut off at the end.
    private static let englishKinds = Set("""
        accentor albatross anhinga ani antbird avocet babbler barbet bee-eater bittern blackbird
        blackcap bluebird bluetail bluethroat bobolink bobwhite booby brambling brant budgerigar
        bufflehead bulbul bullfinch bullfrog bunting bushtit bustard buzzard canary canvasback
        capercaillie caracara cardinal catbird chachalaca chaffinch chat chickadee chicken chiffchaff
        chipmunk chuck-will's-widow chukar cockatiel cockatoo collared-dove condor coot cormorant
        corncrake cowbird coyote crake crane creeper cricket crossbill crow cuckoo curlew currawong
        dickcissel dipper dog dotterel dove dowitcher duck dunlin dunnock eagle eagle-owl egret eider
        falcon fieldfare finch firecrest flamingo flicker flycatcher frigatebird frog fulmar gadwall
        gallinule gannet garganey gnatcatcher godwit goldcrest goldeneye goldfinch goosander goose
        goshawk grackle grebe greenfinch greenshank grosbeak ground-dove grouse guillemot gull gyrfalcon
        harrier hawfinch hawk heron hobby honeycreeper honeyeater hoopoe hornbill hummingbird ibis
        jackdaw jaeger jay junco katydid kestrel killdeer kingbird kingfisher kinglet kiskadee kite
        kittiwake knot kookaburra lapwing lark limpkin linnet longspur loon lorikeet magpie magpie-lark
        mallard martin meadowlark merganser merlin mockingbird moorhen murre myna night-heron nighthawk
        nightingale nightjar noddy nutcracker nuthatch oriole osprey ovenbird owl owlet oystercatcher
        parakeet pardalote parrot partridge parula pauraque peafowl peeper pelican petrel pewee
        phainopepla phalarope pheasant phoebe pigeon pintail pipit pitta plover pochard poorwill
        prairie-chicken ptarmigan puffin pygmy-owl pyrrhuloxia quail quail-dove rail raven razorbill
        redhead redpoll redshank redstart redwing robin roller rook rosefinch rosella ruff sanderling
        sandgrouse sandpiper sapsucker scaup scops-owl scoter screech-owl seedeater serin shag
        shearwater shelduck shoveler shrike siskin skimmer skua skylark smew snipe solitaire sora
        sparrow sparrowhawk spoonbill squirrel starling stilt stint stonechat stork storm-petrel sunbird
        surfbird swallow swamphen swan swift swiftlet tanager tattler teal tern thornbill thrasher
        thrush tit titmouse toad towhee treecreeper treefrog trogon turkey turnstone turtle-dove
        tyrannulet veery verdin vireo vulture wagtail warbler waterthrush waxbill waxwing weaver
        wheatear whimbrel whinchat whip-poor-will whistling-duck whitethroat wigeon willet wood-pewee
        wood-pigeon woodcock woodlark woodpecker woodpigeon wren wrentit wryneck yellowhammer yellowlegs
        yellowthroat
        """.split(whereSeparator: \.isWhitespace).map(String.init))
}
