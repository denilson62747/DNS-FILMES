package com.example

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.example.data.UserPreferencesRepository
import com.example.tracking.ContentIdentifier
import com.example.tracking.ContentType
import com.example.tracking.PlaybackJsonCodec
import com.example.tracking.PlaybackObservability
import com.example.tracking.RealPlaybackTracker
import com.example.tracking.UserPlaybackState
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class PlaybackTrackerTest {

    @Test
    fun `1_abrir_sem_reproduzir_nao_contabiliza_nada`() {
        var nowMs = 1_000_000L
        val persistedStates = mutableListOf<UserPlaybackState>()
        val tracker = RealPlaybackTracker(
            clockMillis = { nowMs },
            onStatePersisted = { persistedStates.add(it) },
        )

        tracker.onPageOpened(
            url = "https://www.pobreflixtv.now/filme/matrix",
            title = "Assistir Matrix Online - Pobreflix",
        )
        nowMs += 120_000L // usuário permaneceu 2 minutos na página sem dar play
        tracker.flushActivePlayback(persistNow = true)

        assertEquals(0, tracker.state.moviesCompletedCount)
        assertEquals(0, tracker.state.seriesCompletedCount)
        assertEquals(0L, tracker.state.totalWatchedSeconds)
        assertTrue(tracker.state.progressByContent.isEmpty())
        assertTrue(tracker.state.sessions.isEmpty())
        assertEquals("movie:matrix", tracker.liveStatus.contentId)
        assertFalse(tracker.liveStatus.isPlaying)
    }

    @Test
    fun `2_reproduzir_5_minutos_e_regra_estrita_de_90_porcento`() {
        var nowMs = 2_000_000L
        val tracker = RealPlaybackTracker(clockMillis = { nowMs })

        // Filme de 320s -> assistir 300s (5 minutos = 93.75%) -> deve marcar completo (>= 90%)
        val movieUrl = "https://www.pobreflixtv.now/filme/curta-teste"
        tracker.onPageOpened(movieUrl, "Curta Teste")

        // Primeiro evento play ancora o relógio (0s contados antes de avançar)
        tracker.onHtml5PlaybackSample(
            isPlaying = true,
            isBuffering = false,
            isAd = false,
            currentTimeSeconds = 0.5,
            durationSeconds = 320.0,
            pageUrl = movieUrl,
            pageTitle = "Curta Teste",
        )
        assertEquals(0L, tracker.state.totalWatchedSeconds)

        // Simula 300 ticks de 1s com posição de vídeo avançando realmente
        for (sec in 1..300) {
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(
                isPlaying = true,
                isBuffering = false,
                isAd = false,
                currentTimeSeconds = 0.5 + sec,
                durationSeconds = 320.0,
                pageUrl = movieUrl,
                pageTitle = "Curta Teste",
            )
        }

        val movieProgress = tracker.state.progressByContent["movie:curta-teste"]
        assertNotNull(movieProgress)
        assertEquals(300L, movieProgress!!.watchedSeconds)
        assertTrue(movieProgress.isCompleted)
        assertEquals(1, tracker.state.moviesCompletedCount)
        assertEquals(1, tracker.state.sessions.size)
        assertEquals(300L, tracker.state.sessions.first().playbackSeconds)

        // Filme longo de 600s -> assistir 300s (50%) -> NÃO pode marcar completo
        val longMovieUrl = "https://www.pobreflixtv.now/filme/filme-longo"
        tracker.onPageOpened(longMovieUrl, "Filme Longo")
        tracker.onHtml5PlaybackSample(true, false, false, 0.0, 600.0, longMovieUrl, "Filme Longo")
        for (sec in 1..300) {
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(true, false, false, sec.toDouble(), 600.0, longMovieUrl, "Filme Longo")
        }
        val longProgress = tracker.state.progressByContent["movie:filme-longo"]!!
        assertEquals(300L, longProgress.watchedSeconds)
        assertFalse(longProgress.isCompleted)
        assertEquals(1, tracker.state.moviesCompletedCount) // ainda só 1 filme completo

        // Episódio /serie/round-6/temporada-1/episodio-2 -> associa série, temporada 1, ep 2
        val epUrl = "https://www.pobreflixtv.now/serie/round-6/temporada-1/episodio-2"
        tracker.onPageOpened(epUrl, "Round 6 1x2")
        tracker.onHtml5PlaybackSample(true, false, false, 0.0, 320.0, epUrl, "Round 6 1x2")
        for (sec in 1..290) { // 290/320 = 90.625%
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(true, false, false, sec.toDouble(), 320.0, epUrl, "Round 6 1x2")
        }
        val epProgress = tracker.state.progressByContent["series:round-6:s1:e2"]!!
        assertEquals(ContentType.EPISODE, epProgress.type)
        assertEquals("series:round-6", epProgress.seriesId)
        assertEquals(1, epProgress.seasonNumber)
        assertEquals(2, epProgress.episodeNumber)
        assertTrue(epProgress.isCompleted)
        assertEquals(1, tracker.state.seriesCompletedCount)
        assertEquals(1, tracker.state.episodesCompletedCount)

        // Duração desconhecida (0.0 ou NaN) -> NUNCA presume conclusão
        val unknownUrl = "https://www.pobreflixtv.now/filme/duracao-desconhecida"
        tracker.onPageOpened(unknownUrl, "Duração Desconhecida")
        tracker.onHtml5PlaybackSample(true, false, false, 0.0, 0.0, unknownUrl, "Duração Desconhecida")
        for (sec in 1..300) {
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(true, false, false, sec.toDouble(), Double.NaN, unknownUrl, "Duração Desconhecida")
        }
        val unknownProgress = tracker.state.progressByContent["movie:duracao-desconhecida"]!!
        assertEquals(300L, unknownProgress.watchedSeconds)
        assertFalse(unknownProgress.isCompleted)
        assertEquals(1, tracker.state.moviesCompletedCount)
    }

    @Test
    fun `3_pausar_3_minutos_buffering_anuncio_e_player_externo_nao_contam`() {
        var nowMs = 3_000_000L
        val tracker = RealPlaybackTracker(clockMillis = { nowMs })
        val movieUrl = "https://www.pobreflixtv.now/filme/interestelar"
        tracker.onPageOpened(movieUrl, "Interestelar")

        // 60s de reprodução real
        tracker.onHtml5PlaybackSample(true, false, false, 0.0, 1800.0, movieUrl, "Interestelar")
        for (sec in 1..60) {
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(true, false, false, sec.toDouble(), 1800.0, movieUrl, "Interestelar")
        }
        assertEquals(60L, tracker.state.sessions.first().playbackSeconds)

        // Pausa de 3 minutos (180s) -> NÃO pode somar em playbackSeconds
        for (step in 1..18) {
            tracker.onHtml5PlaybackSample(false, false, false, 60.0, 1800.0, movieUrl, "Interestelar")
            nowMs += 10_000L
        }
        tracker.onHtml5PlaybackSample(false, false, false, 60.0, 1800.0, movieUrl, "Interestelar")
        assertEquals(60L, tracker.state.progressByContent["movie:interestelar"]!!.watchedSeconds)
        assertEquals(180L, tracker.state.sessions.first().pausedSeconds)

        // Buffering explícito por 60s -> NÃO conta em playbackSeconds
        for (step in 1..6) {
            nowMs += 10_000L
            tracker.onHtml5PlaybackSample(true, true, false, 60.0, 1800.0, movieUrl, "Interestelar")
        }
        assertEquals(60L, tracker.state.progressByContent["movie:interestelar"]!!.watchedSeconds)

        // Vídeo reporta playing=true mas currentTime congelado por >= 2s (travamento/buffer silencioso) -> NÃO conta
        tracker.onHtml5PlaybackSample(true, false, false, 60.0, 1800.0, movieUrl, "Interestelar")
        nowMs += 5_000L
        tracker.onHtml5PlaybackSample(true, false, false, 60.0, 1800.0, movieUrl, "Interestelar")
        assertTrue(tracker.liveStatus.isBuffering)
        assertEquals(60L, tracker.state.progressByContent["movie:interestelar"]!!.watchedSeconds)

        // Anúncio de 30s -> NÃO conta
        for (sec in 1..30) {
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(true, false, true, sec.toDouble(), 30.0, movieUrl, "Interestelar")
        }
        assertEquals(60L, tracker.state.progressByContent["movie:interestelar"]!!.watchedSeconds)
        assertEquals(1, tracker.state.progressByContent.size)

        // Player externo cross-origin sem acesso -> registra limitação e não inventa segundos
        tracker.onExternalPlayerDetected("warezcdn.com", "Iframe de domínio cruzado bloqueado pela Same-Origin Policy.")
        nowMs += 120_000L
        assertEquals(PlaybackObservability.EXTERNAL_RESTRICTED, tracker.liveStatus.observability)
        assertNotNull(tracker.liveStatus.limitationReason)
        assertEquals(60L, tracker.state.progressByContent["movie:interestelar"]!!.watchedSeconds)
    }

    @Test
    fun `4_trocar_de_servidor_nao_duplica_filme_nem_sessao`() {
        var nowMs = 4_000_000L
        val tracker = RealPlaybackTracker(clockMillis = { nowMs })
        val movieUrl = "https://www.pobreflixtv.now/filme/batman"
        tracker.onPageOpened(movieUrl, "Batman")
        tracker.onServerChanged("Canal 1")

        // 120s no Canal 1
        tracker.onHtml5PlaybackSample(true, false, false, 0.0, 600.0, movieUrl, "Batman", "Canal 1")
        for (sec in 1..120) {
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(true, false, false, sec.toDouble(), 600.0, movieUrl, "Batman", "Canal 1")
        }
        assertEquals(120L, tracker.state.progressByContent["movie:batman"]!!.watchedSeconds)

        // Troca de Canal 1 para Canal 2 e reproduz mais 180s
        tracker.onServerChanged("Canal 2")
        tracker.onHtml5PlaybackSample(true, false, false, 120.0, 600.0, movieUrl, "Batman", "Canal 2")
        for (sec in 1..180) {
            nowMs += 1_000L
            tracker.onHtml5PlaybackSample(true, false, false, 120.0 + sec, 600.0, movieUrl, "Batman", "Canal 2")
        }

        assertEquals(1, tracker.state.progressByContent.size)
        assertEquals(1, tracker.state.sessions.size)
        assertEquals(300L, tracker.state.progressByContent["movie:batman"]!!.watchedSeconds)
        assertEquals("Canal 2", tracker.state.progressByContent["movie:batman"]!!.lastServer)
        assertEquals("Canal 1 → Canal 2", tracker.state.sessions.first().serverLabel)
        assertEquals(300L, tracker.state.sessions.first().playbackSeconds)
    }

    @Test
    fun `5_e_6_fechar_durante_reproducao_reabrir_e_isolar_por_usuario`() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val repo1 = UserPreferencesRepository(context)
        repo1.clearPlaybackHistory(UserPlaybackState.DEFAULT_USER_ID)

        var nowMs = 5_000_000L
        val tracker1 = RealPlaybackTracker(
            initialState = repo1.loadPlaybackState(UserPlaybackState.DEFAULT_USER_ID),
            clockMillis = { nowMs },
        )

        val movieUrl = "https://www.pobreflixtv.now/filme/duna-parte-2"
        tracker1.onPageOpened(movieUrl, "Duna Parte 2")
        tracker1.onHtml5PlaybackSample(true, false, false, 0.0, 320.0, movieUrl, "Duna Parte 2", "Canal 1")
        for (sec in 1..300) {
            nowMs += 1_000L
            tracker1.onHtml5PlaybackSample(true, false, false, sec.toDouble(), 320.0, movieUrl, "Duna Parte 2", "Canal 1")
        }

        // Fecha o aplicativo durante reprodução (flush + gravação em disco)
        tracker1.flushActivePlayback(persistNow = true)
        repo1.savePlaybackState(tracker1.state)

        // Simula reabertura do aplicativo com nova instância do repositório e tracker
        val repoReopened = UserPreferencesRepository(context)
        val reloadedState = repoReopened.loadPlaybackState(UserPlaybackState.DEFAULT_USER_ID)
        val trackerReopened = RealPlaybackTracker(initialState = reloadedState)

        assertEquals(1, trackerReopened.state.moviesCompletedCount)
        assertEquals(300L, trackerReopened.state.totalWatchedSeconds)
        assertEquals(1, trackerReopened.state.sessions.size)
        assertEquals("movie:duna-parte-2", trackerReopened.state.sessions.first().contentId)
        assertTrue(trackerReopened.state.progressByContent["movie:duna-parte-2"]!!.isCompleted)

        // Cria um segundo perfil de usuário e garante isolamento total (começa zerado)
        val guestProfile = repoReopened.createUserProfile("Convidado Teste")
        val guestState = repoReopened.loadPlaybackState(guestProfile.userId)
        assertEquals(0, guestState.moviesCompletedCount)
        assertEquals(0L, guestState.totalWatchedSeconds)
        assertTrue(guestState.sessions.isEmpty())
        assertEquals(guestProfile.userId, repoReopened.preferencesFlow.first().activeUserId)

        // Limpa estado de teste do DataStore
        repoReopened.clearPlaybackHistory(UserPlaybackState.DEFAULT_USER_ID)
        repoReopened.clearPlaybackHistory(guestProfile.userId)
        repoReopened.switchUserProfile(UserPlaybackState.DEFAULT_USER_ID)
    }

    @Test
    fun `parser_identifica_corretamente_catalogo_filme_e_episodio`() {
        assertNull(ContentIdentifier.parseFromPage("https://www.pobreflixtv.now/", "DENFLIX"))
        assertNull(ContentIdentifier.parseFromPage("https://www.pobreflixtv.now/filmes", "Filmes"))

        val movie = ContentIdentifier.parseFromPage(
            "https://www.pobreflixtv.now/filme/clube-da-luta",
            "Assistir Clube da Luta Online - Pobreflix",
        )
        assertNotNull(movie)
        assertEquals("movie:clube-da-luta", movie!!.canonicalId)
        assertEquals(ContentType.MOVIE, movie.type)
        assertEquals("Clube da Luta", movie.title)

        val ep = ContentIdentifier.parseFromPage(
            "https://www.pobreflixtv.now/serie/breaking-bad/temporada-3/episodio-7",
            "Breaking Bad 3x7",
        )
        assertNotNull(ep)
        assertEquals("series:breaking-bad:s3:e7", ep!!.canonicalId)
        assertEquals(ContentType.EPISODE, ep.type)
        assertEquals("series:breaking-bad", ep.seriesId)
        assertEquals(3, ep.seasonNumber)
        assertEquals(7, ep.episodeNumber)

        // Codec JSON preserva campos nulos e números exatamente
        val encoded = PlaybackJsonCodec.encodePlaybackState(
            UserPlaybackState(userId = "u1"),
        )
        val decoded = PlaybackJsonCodec.decodePlaybackState(encoded, "u1")
        assertEquals("u1", decoded.userId)
        assertTrue(decoded.sessions.isEmpty())
    }
}
