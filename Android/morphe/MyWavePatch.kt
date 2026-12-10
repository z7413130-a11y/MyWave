package app.spicetify.patches.spotify.extensions

import app.morphe.patcher.extensions.InstructionExtensions.addInstructions
import app.morphe.patcher.extensions.InstructionExtensions.addInstructionsWithLabels
import app.morphe.patcher.extensions.InstructionExtensions.getInstruction
import app.morphe.patcher.extensions.InstructionExtensions.replaceInstruction
import app.morphe.patcher.patch.BytecodePatchContext
import app.morphe.patcher.patch.PatchException
import app.morphe.patcher.patch.bytecodePatch
import app.morphe.patcher.patch.resourcePatch
import app.morphe.patcher.util.proxy.mutableTypes.MutableMethod
import app.morphe.patcher.util.smali.ExternalLabel
import app.spicetify.patches.spotify.spotifyCompatibility
import com.android.tools.smali.dexlib2.Opcode
import com.android.tools.smali.dexlib2.iface.instruction.ReferenceInstruction
import com.android.tools.smali.dexlib2.iface.instruction.OneRegisterInstruction
import com.android.tools.smali.dexlib2.iface.instruction.TwoRegisterInstruction
import com.android.tools.smali.dexlib2.iface.instruction.RegisterRangeInstruction
import javax.xml.parsers.DocumentBuilderFactory

private const val BRIDGE = "Lapp/spicetify/extension/spotify/extensions/nativebridge/"
private const val TABS = BRIDGE + "MyWaveNativeTabs;"
private const val ROUTE = BRIDGE + "MyWaveRouteRegistrar;"
private const val LABEL = "mywave_navigation"
private var labelId: Int? = null

private fun requireAbi(ok: Boolean, reason: String) {
    if (!ok) throw PatchException("MyWave requires Spotify 9.2.4.2644 (148916300): $reason")
}

private val myWaveResourcesPatch = resourcePatch {
    execute {
        val publicXml = get("res/values/public.xml")
        requireAbi(publicXml.isFile, "missing decoded resource table")
        val doc = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(publicXml)
        val entries = doc.getElementsByTagName("public")
        val ids = (0 until entries.length).mapNotNull { i ->
            val entry = entries.item(i) as org.w3c.dom.Element
            if (entry.getAttribute("type") != "string") null else {
                requireAbi(entry.getAttribute("name") != LABEL, "duplicate MyWave resource")
                entry.getAttribute("id").removePrefix("0x").toLong(16)
            }
        }
        requireAbi(ids.isNotEmpty(), "no native string resource IDs")
        val type = ids.first() and 0xffff0000L
        requireAbi(ids.all { (it and 0xffff0000L) == type }, "ambiguous string resource type")
        val next = ids.maxOrNull()!! + 1
        requireAbi((next and 0xffff0000L) == type, "string resource ID space exhausted")
        labelId = next.toInt()
        val publicText = publicXml.readText()
        requireAbi(publicText.count { it == '<' } > 0 && publicText.contains("</resources>"), "invalid resource XML")
        publicXml.writeText(publicText.replace("</resources>", "    <public type=\"string\" name=\"$LABEL\" id=\"0x${next.toString(16)}\" />\n</resources>"))
        for ((dir, title) in listOf("values" to "Wave", "values-ru" to "Волна")) {
            val file = get("res/$dir/mywave.xml")
            requireAbi(!file.exists(), "MyWave resource already exists")
            file.parentFile.mkdirs()
            file.writeText("<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources><string name=\"$LABEL\">$title</string></resources>\n")
        }
    }
}

private fun BytecodePatchContext.exact(owner: String, name: String, params: List<String>, result: String, registers: Int): MutableMethod {
    val method = mutableClassDefBy(owner).methods.singleOrNull { it.name == name && it.returnType == result && it.parameterTypes.map { t -> t.toString() } == params }
        ?: throw PatchException("MyWave: missing exact ABI $owner->$name")
    requireAbi(method.implementation?.registerCount == registers, "register layout changed in $owner->$name")
    return method
}
private fun MutableMethod.anchor(opcode: Opcode, ref: String): Int {
    val matches = implementation!!.instructions.withIndex().filter { (_, ins) -> ins.opcode == opcode && (ins as? ReferenceInstruction)?.reference.toString() == ref }
    if (matches.size != 1) throw PatchException("MyWave: unexpected ABI anchor $ref ($opcode)")
    return matches.single().index
}

/** Selected separately in Morphe. Its dependency supplies the existing live-library bridge. */
@Suppress("unused")
val myWavePatch = bytecodePatch(
    name = "MyWave",
    description = "Adds Wave as a native Spotify bottom tab, with its own destination. Automatically installs Spicetify extensions.",
    default = false,
) {
    compatibleWith(spotifyCompatibility)
    dependsOn(extensionsPatch, myWaveResourcesPatch)
    execute {
        val id = labelId ?: throw PatchException("MyWave: string resource patch was not executed")
        mutableClassDefBy(TABS).methods.single { it.name == "label" }.replaceInstruction(0, "const v0, 0x${id.toUInt().toString(16)}")

        // The native enum has six existing constants. Append, never replace/re-number them.
        val identity = exact("Lp/pgq0;", "<clinit>", emptyList(), "V", 8)
        val enumStore = identity.anchor(Opcode.SPUT_OBJECT, "Lp/pgq0;->f:[Lp/pgq0;")
        requireAbi((identity.implementation!!.instructions[enumStore] as OneRegisterInstruction).registerA == 0 && identity.implementation!!.instructions[enumStore + 1].opcode == Opcode.RETURN_VOID, "native enum layout changed")
        identity.addInstructions(enumStore + 1, """
            new-instance v1, Lp/pgq0;
            const-string v2, "MYWAVE"
            const/4 v3, 0x6
            invoke-direct {v1, v2, v3}, Ljava/lang/Enum;-><init>(Ljava/lang/String;I)V
            sget-object v0, Lp/pgq0;->f:[Lp/pgq0;
            const/4 v2, 0x7
            invoke-static {v0, v2}, Ljava/util/Arrays;->copyOf([Ljava/lang/Object;I)[Ljava/lang/Object;
            move-result-object v0
            check-cast v0, [Lp/pgq0;
            const/4 v2, 0x6
            aput-object v1, v0, v2
            sput-object v0, Lp/pgq0;->f:[Lp/pgq0;
        """.trimIndent())

        // rip0 builds its enum map and feature map AFTER storing this source set. Include Wave before both.
        val raw = exact("Lp/rip0;", "<init>", List(5) { "Lp/kip0;" } + "I", "V", 10)
        val rawStore = raw.anchor(Opcode.IPUT_OBJECT, "Lp/rip0;->a:Ljava/util/LinkedHashSet;")
        val rawRegs = raw.implementation!!.instructions[rawStore] as TwoRegisterInstruction
        requireAbi(rawRegs.registerA == 1 && rawRegs.registerB == 3, "raw tab set registers changed")
        raw.addInstructions(rawStore + 1, "invoke-static {v1}, $TABS->insertRaw(Ljava/util/LinkedHashSet;)V")

        // The stock lazy factory converts five named fields, not every raw model. Add the same Wave model
        // to the native rendered collection using rip0.a, preserving the model's real state flow.
        val render = exact("Lp/l3l0;", "invoke", emptyList(), "Ljava/lang/Object;", 19)
        val renderCtor = render.anchor(Opcode.INVOKE_DIRECT_RANGE, "Lp/peq0;-><init>(Lp/neq0;Lp/neq0;Lp/neq0;Lp/neq0;Lp/neq0;)V")
        val renderRegs = render.implementation!!.instructions[renderCtor] as RegisterRangeInstruction
        requireAbi(renderRegs.startRegister == 7 && renderRegs.registerCount == 6 && render.implementation!!.instructions[renderCtor + 1].opcode == Opcode.RETURN_OBJECT, "native model conversion layout changed")
        render.addInstructions(renderCtor + 1, """
            move-object/from16 v0, p0
            iget-object v0, v0, Lp/l3l0;->b:Ljava/lang/Object;
            check-cast v0, Lp/rip0;
            invoke-static {v7, v0}, $TABS->insertRendered(Lp/peq0;Lp/rip0;)V
        """.trimIndent())

        // Register with the stock route registry; the factory creates an ordinary Spotify Fragment.
        val registry = exact("Lp/mlh;", "<init>", listOf("Lp/mv60;", "Lp/raq0;", "Lp/mjm;", "Lp/y730;"), "V", 5)
        val registryStore = registry.anchor(Opcode.IPUT_OBJECT, "Lp/mlh;->e:Ljava/lang/Object;")
        val registryRegs = registry.implementation!!.instructions[registryStore] as TwoRegisterInstruction
        requireAbi(registryRegs.registerA == 1 && registryRegs.registerB == 0 && registry.implementation!!.instructions[registryStore + 1].opcode == Opcode.RETURN_VOID, "route registry layout changed")
        registry.addInstructions(registryStore + 1, "invoke-static {v1, p2}, $ROUTE->register(Lp/t3i;Lp/raq0;)V")

        // Prevent a generic unknown-URI matcher from colliding with our exact registered route.
        val resolver = exact("Lp/vre;", "f", listOf("Lp/g571;"), "Ljava/util/List;", 5)
        resolver.addInstructionsWithLabels(0, """
            iget-object v0, p0, Lp/vre;->a:Ljava/util/List;
            invoke-static {v0, p1}, $ROUTE->onlyMine(Ljava/util/List;Lp/g571;)Ljava/util/List;
            move-result-object v0
            if-eqz v0, :stock
            return-object v0
        """.trimIndent(), ExternalLabel("stock", resolver.getInstruction(0)))

        // This is an in-app destination: the existing SpotifyMainActivity receives the stock
        // onNewIntent path even if the package manager does not advertise the new exact URI.
        val inApp = exact("Lp/ggp0;", "b", listOf("Landroid/content/Intent;"), "Z", 5)
        inApp.addInstructionsWithLabels(0, """
            invoke-static {p1}, $ROUTE->isWaveIntent(Landroid/content/Intent;)Z
            move-result v0
            if-eqz v0, :stock
            iget-object v0, p0, Lp/ggp0;->a:Landroid/app/Activity;
            instance-of v0, v0, Lcom/spotify/music/SpotifyMainActivity;
            if-eqz v0, :stock
            const/4 v0, 0x1
            return v0
        """.trimIndent(), ExternalLabel("stock", inApp.getInstruction(0)))

        // Native navigation2 resolves the root by URI. Keep a distinct root, not Home/Search aliases.
        val compat = exact("Lp/pbq0;", "d", listOf("Landroid/content/Intent;"), "Lp/sjp0;", 5)
        compat.addInstructionsWithLabels(0, """
            invoke-static {p1}, $ROUTE->isWaveIntent(Landroid/content/Intent;)Z
            move-result v0
            if-eqz v0, :stock
            invoke-static {}, $TABS->root()Lp/sjp0;
            move-result-object v0
            return-object v0
        """.trimIndent(), ExternalLabel("stock", compat.getInstruction(0)))

        // The legacy-to-navigation2 compatibility diagnostic has a closed ordinal switch. Route our
        // new identity to its matching root before that switch, not to an unrelated existing tab.
        val rootCheck = exact("Lp/jqz0;", "invokeSuspend", listOf("Ljava/lang/Object;"), "Ljava/lang/Object;", 24)
        val rootSwitch = rootCheck.anchor(Opcode.SGET_OBJECT, "Lp/lqi;->a:[I")
        val rootAfter = rootCheck.implementation!!.instructions.withIndex().firstOrNull { (i, ins) ->
            i > rootSwitch && ins.opcode == Opcode.IGET_OBJECT && (ins as? ReferenceInstruction)?.reference.toString() == "Lp/x661;->b:Ljava/lang/Class;"
        }?.index ?: throw PatchException("MyWave: missing CompatTabs diagnostic join")
        rootCheck.addInstructionsWithLabels(rootSwitch, """
            invoke-static {v0}, $TABS->isWaveTab(Lp/pgq0;)Z
            move-result v5
            if-eqz v5, :stock
            invoke-static {}, $TABS->root()Lp/sjp0;
            move-result-object v0
            goto :join
        """.trimIndent(), ExternalLabel("stock", rootCheck.getInstruction(rootSwitch)), ExternalLabel("join", rootCheck.getInstruction(rootAfter)))

        // No fabricated first-party Spotify analytics: return the native nullable no-event result
        // only for our custom tab. The click itself still travels through Spotify's own handler.
        val analytics = exact("Lp/mqt;", "l", List(4) { "Ljava/lang/Object;" }, "Ljava/lang/Object;", 7)
        analytics.addInstructionsWithLabels(0, """
            move-object v0, p4
            check-cast v0, Lp/tdq0;
            invoke-static {v0}, $TABS->isWaveClick(Lp/tdq0;)Z
            move-result v0
            if-eqz v0, :stock
            const/4 v0, 0x0
            return-object v0
        """.trimIndent(), ExternalLabel("stock", analytics.getInstruction(0)))
    }
}
