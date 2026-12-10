package app.spicetify.patches.spotify.extensions

import app.morphe.patcher.extensions.InstructionExtensions.addInstructions
import app.morphe.patcher.extensions.InstructionExtensions.addInstructionsWithLabels
import app.morphe.patcher.extensions.InstructionExtensions.getInstruction
import app.morphe.patcher.extensions.InstructionExtensions.replaceInstruction
import app.morphe.patcher.patch.BytecodePatchContext
import app.morphe.patcher.patch.PatchException
import app.morphe.patcher.patch.bytecodePatch
import app.morphe.patcher.util.proxy.mutableTypes.MutableMethod
import app.morphe.patcher.util.smali.ExternalLabel
import app.spicetify.patches.spotify.spotifyCompatibility
import com.android.tools.smali.dexlib2.Opcode
import com.android.tools.smali.dexlib2.iface.instruction.ReferenceInstruction
import com.android.tools.smali.dexlib2.iface.instruction.OneRegisterInstruction
import com.android.tools.smali.dexlib2.iface.instruction.TwoRegisterInstruction
import com.android.tools.smali.dexlib2.iface.instruction.RegisterRangeInstruction
import com.android.tools.smali.dexlib2.iface.instruction.FiveRegisterInstruction

private const val BRIDGE = "Lapp/spicetify/extension/spotify/extensions/nativebridge/"
private const val TABS = BRIDGE + "MyWaveNativeTabs;"
private const val ROUTE = BRIDGE + "MyWaveRouteRegistrar;"

private fun requireAbi(ok: Boolean, reason: String) {
    if (!ok) throw PatchException("MyWave requires Spotify 9.2.4.2644 (148916300): $reason")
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
    description = "Adds Wave as a native Spotify bottom tab, with its own destination. No external Spicetify patch required.",
    default = false,
) {
    compatibleWith(spotifyCompatibility)
    dependsOn(myWaveMenuPatch)
    execute {
        // Read only the accepted PCM in Spotify's local playback driver. Keep the original write
        // arguments, result, buffer position and exceptions via an exact static delegate.
        val audio = exact("Lcom/spotify/playbacknative/AudioDriver;", "write", listOf("[B", "I"), "I", 8)
        val audioCall = audio.anchor(Opcode.INVOKE_VIRTUAL, "Landroid/media/AudioTrack;->write(Ljava/nio/ByteBuffer;II)I")
        val audioRegs = audio.implementation!!.instructions[audioCall] as FiveRegisterInstruction
        requireAbi(audioRegs.registerCount == 4 && audioRegs.registerC == 0 && audioRegs.registerD == 6 && audioRegs.registerE == 7 && audioRegs.registerF == 1, "PCM write registers changed")
        requireAbi(audio.implementation!!.instructions[audioCall + 1].opcode == Opcode.MOVE_RESULT, "PCM write result changed")
        audio.replaceInstruction(audioCall, "invoke-static {v0, v6, v7, v1}, Lapp/spicetify/extension/spotify/extensions/MyWaveBass;->write(Landroid/media/AudioTrack;Ljava/nio/ByteBuffer;II)I")

        // Observe Spotify's own already-authenticated account scope. The native call and all
        // its original arguments/results remain intact. The same scope clears on shutdown.
        val account = "Lapp/spicetify/extension/spotify/extensions/MyWaveAccount;"
        val userDirectory = exact("Lp/w5m1;", "<init>", listOf("Lp/p0a1;", "Lcom/spotify/appstorage/userdirectory/UserDirectoryCachePaths;"), "V", 5)
        val userRead = userDirectory.anchor(Opcode.INVOKE_VIRTUAL, "Lcom/spotify/connectivity/auth/NativeSession;->getCanonicalUsername()Ljava/lang/String;")
        val userResult = userDirectory.implementation!!.instructions[userRead + 1]
        requireAbi(userResult.opcode == Opcode.MOVE_RESULT_OBJECT && (userResult as OneRegisterInstruction).registerA == 3, "native account result changed")
        userDirectory.addInstructions(userRead + 2, "invoke-static {p0, v3}, $account->capture(Ljava/lang/Object;Ljava/lang/String;)V")
        val userShutdown = exact("Lp/w5m1;", "shutdown", emptyList(), "V", 1)
        userShutdown.addInstructions(0, "invoke-static {p0}, $account->clear(Ljava/lang/Object;)V")

        // The APK already defines string/mixing_transition_wave (0x7f121cfb).
        // Do not create resource XML or allocate IDs: Morphe 2.8.2 rejected that in 0.6.0.
        // Use the stock Compose string resolver for every tab; localize the reused label only
        // at the native bottom-tab label call site (the mixing UI is not modified).
        val tabLabel = exact("Lp/oeq0;", "b", listOf("Lp/h9i1;", "Lp/xzo0;", "Lp/nvk;", "I", "I"), "V", 27)
        val labelCall = tabLabel.anchor(Opcode.INVOKE_STATIC, "Lp/rji;->Y(Lp/nvk;I)Ljava/lang/String;")
        val labelRegs = tabLabel.implementation!!.instructions[labelCall] as FiveRegisterInstruction
        requireAbi(labelRegs.registerCount == 2 && labelRegs.registerC == 0 && labelRegs.registerD == 6, "native label resolver registers changed")
        requireAbi((tabLabel.implementation!!.instructions[labelCall - 1] as? ReferenceInstruction)?.reference.toString() == "Lp/oeq0;->e:I", "native label field changed")
        tabLabel.replaceInstruction(labelCall, "invoke-static {v0, v6}, $TABS->resolveLabel(Lp/nvk;I)Ljava/lang/String;")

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
