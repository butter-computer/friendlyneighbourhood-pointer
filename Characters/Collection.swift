// This list controls both display order and the available desktop companions.
// Resolve by stable ID so that reordering an evolution family cannot change a saved selection.
private func pick(_ family:[Pal],_ id:String,_ name:String? = nil) -> Pal {
    guard let source = family.first(where: { $0.id == id }) else { fatalError("Missing pal " + id) }
    return Pal(id:id,name:name ?? source.name,family:source.family,stage:1,
               color:source.color,power:"",draw:source.draw)
}

let catalog = [
    pick(family_softpokepika,"dex-025"),
    pick(family_softpokeevee,"dex-133"),
    pick(family_softpokeevee,"dex-197"),
    pick(family_softpokeghost,"dex-092"),
    pick(family_softbunny,"bunny-2","Bunny"),
    pick(family_softcats,"soot","Black Cat"),
    pick(family_softsnow,"snow"),
    pick(family_softdog,"shiba-1","Shiba"),
    pick(family_softfox,"fox-2","Red Fox"),
    pick(family_softotter,"otter-1","Otter"),
    pick(family_softpocketpets,"biscuit"),
    pick(family_softplush,"marshmallow"),
    pick(family_softpocketpets,"puddle"),
    pick(family_softplush,"clover")
]
