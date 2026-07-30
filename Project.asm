; Semester Project 
; CS - 234: Computer Organization and Assembly Language
; Submitted By: Hamna Siddiqui - 509083 and Areej Fatima - 502290
; Submitted To: Dr. Sara Shakil

INCLUDE Irvine32.inc
	; Constants      
    MAX_CANDS EQU 10           ; max candidates supported
    NAME_LEN EQU 32            ; bytes per candidate name (incl 0)
    MAX_VOTERS EQU 200         ; max voter IDs tracked
    ADMIN_MAX_TRIES EQU 10     ; wrong-password attempts before admin lockout
    UNI_ID_LEN EQU 20          ; bytes per registered voter's university ID (incl 0)

.data
    ; Candidates (runtime-managed)
    candidateCount DWORD 3
    candidateNames BYTE (MAX_CANDS * NAME_LEN) DUP(0)
    
	votes DWORD MAX_CANDS DUP(0)

	admin_pass BYTE "1234", 0
	pass_input BYTE 10 DUP(0)
    admin_failCount DWORD 0
    admin_locked BYTE 0

    ; Voter registry
    voterCount DWORD 0
    nextVoterID DWORD 1
    voterIDs DWORD MAX_VOTERS DUP(0)
    voterUniID BYTE (MAX_VOTERS * UNI_ID_LEN) DUP(0)
    voterNames BYTE (MAX_VOTERS * NAME_LEN) DUP(0)
    voterVotedFor BYTE MAX_VOTERS DUP(0)

    ; Persistence: file names, format-check magic number, and I/O scratch
    CandFileName BYTE "candidates.dat", 0
    VotersFileName BYTE "voters.dat", 0
    ResultsFileName BYTE "results.txt", 0
    AuditFileName BYTE "audit_log.txt", 0
    fileMagic DWORD 0BEEF1234h
    readMagicBuf DWORD 0
    gBytesIO DWORD 0
    sysTime SYSTEMTIME <>
    regUniIDBuf BYTE UNI_ID_LEN DUP(0)
    lineBuf BYTE 160 DUP(0)
    resultsBuf BYTE 8192 DUP(0)
    outCursor DWORD 0
    auditLen DWORD 0

    msg_audit_voter BYTE " | VoterID=", 0
    msg_audit_cand BYTE " | Candidate=", 0

    confirmBuf BYTE 8 DUP(0)
    YES_STR BYTE "YES", 0

    ; Strings
	banner BYTE "        ELECTRONIC VOTING MACHINE ", 0Ah, 0

    ; Main landing menu
    main_menu_hdr  BYTE 0Ah, "  What would you like to do?", 0Ah, 0
    main_opt_vote  BYTE "  [V]  Voter Login / Register", 0Ah, 0
    main_opt_admin BYTE "  [A]  Admin Panel", 0Ah, 0
    main_opt_exit  BYTE "  [X]  Exit Program", 0Ah, 0
    main_prompt    BYTE 0Ah, "  Enter choice (V / A / X): ", 0

    ; Voter login / registration screen
    reg_hdr BYTE 0Ah, "      Voter Registration ", 0Ah, 0
    msg_uniid_prompt BYTE 0Ah, "  Enter your University ID: ", 0
    msg_already_reg BYTE 0Ah, "  You are already registered. Your Voter ID is: ", 0
    msg_reg_success BYTE 0Ah, "  Registration successful! Your Voter ID is: ", 0
    msg_remember BYTE " (remember this to vote)", 0Ah, 0
    msg_not_registered BYTE 0Ah, "  This Voter ID is not registered. Press Enter with no ID next time to register as new.", 0Ah, 0

    ; Voter menu (shown only after a successful login/registration)
    voter_menu_hdr BYTE 0Ah, "  Welcome! What would you like to do?", 0Ah, 0
    voter_opt_cast BYTE "  [1]  Cast a Vote", 0Ah, 0
    voter_opt_back BYTE "  [2]  Back to Main Menu", 0Ah, 0
    voter_prompt BYTE 0Ah, "  Enter choice (1 / 2): ", 0

    ; Candidate selection header
	menu_hdr BYTE 0Ah, "  Select a candidate:", 0Ah, 0   
    prompt   BYTE 0Ah, "  Enter candidate number: ", 0

	msg_voteok BYTE 0Ah, "  Vote cast successfully.", 0Ah, 0
    msg_voteblocked BYTE 0Ah, "  This Voter ID has already cast a vote.", 0Ah, 0
	msg_invalid BYTE 0Ah, "  Invalid input. Please try again.", 0Ah, 0    

	admin_hdr BYTE 0Ah, "      Admin Panel ", 0Ah, 0
	pass_prompt BYTE "  Enter admin password: ", 0
	pass_ok BYTE 0Ah, "  Access granted.", 0Ah, 0
	pass_fail BYTE 0Ah, "  Wrong password!", 0Ah, 0
    pass_locked_msg BYTE 0Ah, "  Admin account locked after too many failed attempts.", 0Ah, 0
    attempts_left_msg BYTE "  Attempts remaining: ", 0

    res_hdr BYTE 0Ah, "  ELECTION RESULTS", 0Ah, 0Ah, 0
	res_cand BYTE "  Candidate : ", 0
    res_voters_lbl BYTE "  Voted by  : ", 0
    res_no_voters BYTE "(none)", 0
	res_total BYTE "  Total Votes Cast : ", 0
    res_voters BYTE "  Total Voters     : ", 0
    res_winner BYTE 0Ah, "  WINNER: ", 0
    res_tie BYTE 0Ah, "  TIE between: ", 0

	adm_opt1 BYTE 0Ah, "  [1]  View Results", 0Ah, 0
	adm_opt2 BYTE "  [2]  Reset All Votes", 0Ah, 0
	adm_opt3 BYTE "  [3]  Add Candidate", 0Ah, 0
    adm_opt4 BYTE "  [4]  Delete Candidate", 0Ah, 0
	adm_opt5 BYTE "  [5]  Export Results to File", 0Ah, 0
	adm_opt6 BYTE "  [6]  Full Reset (New Election)", 0Ah, 0
	adm_opt7 BYTE "  [7]  Exit to Main Menu", 0Ah, 0
	adm_prompt BYTE 0Ah, "  Admin choice: ", 0
	msg_reset BYTE 0Ah, "  All votes have been reset.", 0Ah, 0
	msg_exit BYTE 0Ah, "  Returning to main menu", 0Ah, 0
	msg_exported BYTE 0Ah, "  Results exported to results.txt", 0Ah, 0
	msg_admerr BYTE 0Ah, "  Invalid option. Please choose 1-7.", 0Ah, 0
    msg_fullreset_warn BYTE 0Ah, "  WARNING: This erases ALL registered voters and all votes. This cannot be undone.", 0Ah, 0
    msg_fullreset_prompt BYTE "  Type YES to confirm, or anything else to cancel: ", 0
    msg_fullreset_done BYTE 0Ah, "  Full reset complete. All voters and votes have been cleared.", 0Ah, 0
    msg_fullreset_cancel BYTE 0Ah, "  Cancelled. No changes made.", 0Ah, 0
    msg_cand_full BYTE 0Ah, "  Cannot add: candidate list is full.", 0Ah, 0
    msg_cand_empty BYTE 0Ah, "  No candidates to delete.", 0Ah, 0
    msg_enter_name BYTE 0Ah, "  Enter candidate name: ", 0
    msg_deleted BYTE 0Ah, "  Candidate deleted.", 0Ah, 0
    msg_added BYTE 0Ah, "  Candidate added.", 0Ah, 0
    msg_voter_prompt BYTE 0Ah, "  Enter your Voter ID, or press Enter if you're new and need to register: ", 0
    msg_voter_full BYTE 0Ah, "  Voter registry is full.", 0Ah, 0
    msg_presskey BYTE 0Ah, "  Press any key to continue", 0
    msg_comma BYTE ", ", 0

    Cand1 BYTE "Alice Johnson",0
    Cand2 BYTE "Bob Williams",0
    Cand3 BYTE "Carol Davis",0

.code
main PROC
    call InitCandidates    ; hardcoded fallback seed, used only if candidates.dat is missing/bad
    call LoadCandidates
    call LoadVoters

VoteLoop:
	call DisplayMainMenu
	call ReadMainChoice       ; eax=1 voter entry, -1 admin, -2 exit, 0 invalid

    cmp eax, -2
    je ExitProgram
    cmp eax, -1
    je DoAdmin
    cmp eax, 1
    je DoVote

    ; invalid choice
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_invalid
    call WriteString
    jmp AfterAction

ExitProgram:
    invoke ExitProcess, 0

DoAdmin:
    call AdminPanel
    jmp VoteLoop

DoVote:
    call VoterEntry
    jmp AfterAction

AfterAction:
    mov eax, 1000       ;1000 loop cycles = 1 second delay (ish)
    call Delay
    jmp VoteLoop

main ENDP

; Copies the 3 hardcoded seed names into the runtime-managed candidateNames array.
InitCandidates PROC
    lea edi, candidateNames
    mov edx, OFFSET Cand1
    mov ecx, NAME_LEN
    call CopyZStringToFixed

    lea edi, [candidateNames + NAME_LEN * 1]
    mov edx, OFFSET Cand2
    mov ecx, NAME_LEN
    call CopyZStringToFixed

    lea edi, [candidateNames + NAME_LEN * 2]
    mov edx, OFFSET Cand3
    mov ecx, NAME_LEN
    call CopyZStringToFixed
    ret
InitCandidates ENDP


; in:  edx -> 0-terminated source
;      edi -> destination fixed buffer
;      ecx -> width of destination buffer in bytes (caller sets this; e.g. NAME_LEN or UNI_ID_LEN)
CopyZStringToFixed PROC uses esi ecx
    mov esi, edx                ; using ESI as source iterator
_cpy:
    mov al, [esi]
    mov [edi], al
    inc esi
    inc edi
    dec ecx
    test al, al                 ; ZF set if we just copied the null terminator
    je _pad
    cmp ecx, 0
    jne _cpy
    mov BYTE PTR [edi-1], 0
_pad:
    cmp ecx, 0
    je _done
    xor al, al                 ; clear al 
_padLoop:
    mov [edi], al
    inc edi
    dec ecx
    jne _padLoop
_done:
    ret
CopyZStringToFixed ENDP

;================================================================
; PERSISTENCE / FILE I/O LAYER
; Irvine32.inc in this toolchain has no file procs of its own, so
; these call the raw Win32 API (CreateFile/ReadFile/WriteFile/
; CloseHandle) prototyped in SmallWin.inc and linked via kernel32.lib.
;================================================================

; OpenForRead: in edx -> filename. out eax = handle, or INVALID_HANDLE_VALUE
OpenForRead PROC
    invoke CreateFile, edx, GENERIC_READ, 0, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    ret
OpenForRead ENDP

; OpenForWrite: in edx -> filename. out eax = handle (file is created/truncated)
OpenForWrite PROC
    invoke CreateFile, edx, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    ret
OpenForWrite ENDP

; OpenForAppend: in edx -> filename. out eax = handle positioned at end-of-file
OpenForAppend PROC
    invoke CreateFile, edx, GENERIC_WRITE, 0, 0, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je _oaDone
    push eax
    invoke SetFilePointer, eax, 0, 0, FILE_END
    pop eax
_oaDone:
    ret
OpenForAppend ENDP

; ReadBlock: in eax = handle, edx -> buffer, ecx = bytes to read. out eax = bytes actually read
ReadBlock PROC
    push ebx
    mov ebx, eax
    invoke ReadFile, ebx, edx, ecx, ADDR gBytesIO, 0
    mov eax, gBytesIO
    pop ebx
    ret
ReadBlock ENDP

; WriteBlock: in eax = handle, edx -> buffer, ecx = bytes to write. out eax = bytes actually written
WriteBlock PROC
    push ebx
    mov ebx, eax
    invoke WriteFile, ebx, edx, ecx, ADDR gBytesIO, 0
    mov eax, gBytesIO
    pop ebx
    ret
WriteBlock ENDP

; CloseF: in eax = handle
CloseF PROC
    invoke CloseHandle, eax
    ret
CloseF ENDP

;----------------------------------------------------------------
; Candidate persistence: candidates.dat layout is
;   magic (4) | candidateCount (4) | candidateNames (MAX_CANDS*NAME_LEN) | votes (MAX_CANDS*4)
;----------------------------------------------------------------

SaveCandidates PROC
    pushad
    mov edx, OFFSET CandFileName
    call OpenForWrite
    cmp eax, INVALID_HANDLE_VALUE
    je _scDone
    mov ebx, eax

    mov eax, ebx
    mov edx, OFFSET fileMagic
    mov ecx, 4
    call WriteBlock

    mov eax, ebx
    mov edx, OFFSET candidateCount
    mov ecx, 4
    call WriteBlock

    mov eax, ebx
    lea edx, candidateNames
    mov ecx, MAX_CANDS * NAME_LEN
    call WriteBlock

    mov eax, ebx
    lea edx, votes
    mov ecx, MAX_CANDS * 4
    call WriteBlock

    mov eax, ebx
    call CloseF
_scDone:
    popad
    ret
SaveCandidates ENDP

; LoadCandidates: reads candidates.dat if present and valid; otherwise keeps
; the hardcoded seed already placed by InitCandidates and writes it out fresh.
LoadCandidates PROC
    pushad
    mov edx, OFFSET CandFileName
    call OpenForRead
    cmp eax, INVALID_HANDLE_VALUE
    je _lcBootstrap
    mov ebx, eax

    mov eax, ebx
    mov edx, OFFSET readMagicBuf
    mov ecx, 4
    call ReadBlock
    cmp eax, 4
    jne _lcCloseBootstrap
    mov eax, readMagicBuf
    cmp eax, fileMagic
    jne _lcCloseBootstrap

    mov eax, ebx
    mov edx, OFFSET candidateCount
    mov ecx, 4
    call ReadBlock

    mov eax, ebx
    lea edx, candidateNames
    mov ecx, MAX_CANDS * NAME_LEN
    call ReadBlock

    mov eax, ebx
    lea edx, votes
    mov ecx, MAX_CANDS * 4
    call ReadBlock

    mov eax, ebx
    call CloseF
    jmp _lcDone

_lcCloseBootstrap:
    mov eax, ebx
    call CloseF
_lcBootstrap:
    mov candidateCount, 3          ; matches the 3 names InitCandidates already seeded
    call SaveCandidates
_lcDone:
    popad
    ret
LoadCandidates ENDP

;----------------------------------------------------------------
; Voter registry persistence: voters.dat layout is
;   magic (4) | voterCount (4) | nextVoterID (4) | voterIDs (MAX_VOTERS*4)
;   | voterUniID (MAX_VOTERS*UNI_ID_LEN) | voterNames (MAX_VOTERS*NAME_LEN)
;   | voterVotedFor (MAX_VOTERS*1)
;----------------------------------------------------------------

SaveVoters PROC
    pushad
    mov edx, OFFSET VotersFileName
    call OpenForWrite
    cmp eax, INVALID_HANDLE_VALUE
    je _svDone
    mov ebx, eax

    mov eax, ebx
    mov edx, OFFSET fileMagic
    mov ecx, 4
    call WriteBlock

    mov eax, ebx
    mov edx, OFFSET voterCount
    mov ecx, 4
    call WriteBlock

    mov eax, ebx
    mov edx, OFFSET nextVoterID
    mov ecx, 4
    call WriteBlock

    mov eax, ebx
    lea edx, voterIDs
    mov ecx, MAX_VOTERS * 4
    call WriteBlock

    mov eax, ebx
    lea edx, voterUniID
    mov ecx, MAX_VOTERS * UNI_ID_LEN
    call WriteBlock

    mov eax, ebx
    lea edx, voterNames
    mov ecx, MAX_VOTERS * NAME_LEN
    call WriteBlock

    mov eax, ebx
    lea edx, voterVotedFor
    mov ecx, MAX_VOTERS
    call WriteBlock

    mov eax, ebx
    call CloseF
_svDone:
    popad
    ret
SaveVoters ENDP

; LoadVoters: reads voters.dat if present and valid; otherwise starts with an
; empty registry (voterCount=0, nextVoterID=1, already the .data defaults)
; and writes a fresh file so later saves have something to overwrite.
LoadVoters PROC
    pushad
    mov edx, OFFSET VotersFileName
    call OpenForRead
    cmp eax, INVALID_HANDLE_VALUE
    je _lvBootstrap
    mov ebx, eax

    mov eax, ebx
    mov edx, OFFSET readMagicBuf
    mov ecx, 4
    call ReadBlock
    cmp eax, 4
    jne _lvCloseBootstrap
    mov eax, readMagicBuf
    cmp eax, fileMagic
    jne _lvCloseBootstrap

    mov eax, ebx
    mov edx, OFFSET voterCount
    mov ecx, 4
    call ReadBlock

    mov eax, ebx
    mov edx, OFFSET nextVoterID
    mov ecx, 4
    call ReadBlock

    mov eax, ebx
    lea edx, voterIDs
    mov ecx, MAX_VOTERS * 4
    call ReadBlock

    mov eax, ebx
    lea edx, voterUniID
    mov ecx, MAX_VOTERS * UNI_ID_LEN
    call ReadBlock

    mov eax, ebx
    lea edx, voterNames
    mov ecx, MAX_VOTERS * NAME_LEN
    call ReadBlock

    mov eax, ebx
    lea edx, voterVotedFor
    mov ecx, MAX_VOTERS
    call ReadBlock

    mov eax, ebx
    call CloseF
    jmp _lvDone

_lvCloseBootstrap:
    mov eax, ebx
    call CloseF
_lvBootstrap:
    call SaveVoters
_lvDone:
    popad
    ret
LoadVoters ENDP

; screen with Vote / Admin / Exit
DisplayMainMenu PROC
    call clrscr

    mov eax, brown + (black * 16)
    call SetTextColor
    mov edx, OFFSET banner
    call WriteString

    mov eax, lightGray + (black * 16)
    call SetTextColor
    mov edx, OFFSET main_menu_hdr
    call WriteString

    mov eax, lightCyan + (black * 16)
    call SetTextColor
    mov edx, OFFSET main_opt_vote
    call WriteString

    mov eax, lightCyan + (black * 16)
    call SetTextColor
    mov edx, OFFSET main_opt_admin
    call WriteString

    mov eax, lightCyan + (black * 16)
    call SetTextColor    
    mov edx, OFFSET main_opt_exit
    call WriteString

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET main_prompt
    call WriteString
    ret
DisplayMainMenu ENDP

; ReadMainChoice
; Returns: eax=1 (voter entry - login or register), eax=-1 (admin), eax=-2 (exit), eax=0 (invalid)
ReadMainChoice PROC
    call ReadChar
    call WriteChar

    cmp al, 'a'
    jb @F
    cmp al, 'z'
    ja @F
    sub al, 32     ; make it capital
@@:
    cmp al, 'V'
    je _Vote
    cmp al, 'A'
    je _Admin
    cmp al, 'X'
    je _Exit

    xor eax, eax
    ret
_Vote:
    mov eax, 1
    ret
_Admin:
    mov eax, -1
    ret
_Exit:
    mov eax, -2
    ret
ReadMainChoice ENDP

; VoterEntry: unified voter login/registration entry point (main menu [V]).
; Type an existing Voter ID to log in, or press Enter with nothing typed to
; register as a new voter (a first-time voter has no Voter ID yet to log in with).
VoterEntry PROC
    pushad
    call clrscr

    mov eax, brown + (black * 16)
    call SetTextColor
    mov edx, OFFSET banner
    call WriteString

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_voter_prompt
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor

    call ReadVoterID          ; returns eax = voterID, or 0 if empty input (= "I'm new")
    cmp eax, 0
    je _veRegisterNew

    mov edi, eax              ; edi = voterID
    call FindVoterIndex       ; in: edi=voterID, out: eax=index or -1
    cmp eax, -1
    jne _veKnownVoter

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_not_registered
    call WriteString
    jmp _veDone

_veKnownVoter:
    mov ebx, eax              ; ebx = voter registry index
    mov al, voterVotedFor[ebx]
    cmp al, 0
    je _veShowMenu

    ; Already voted
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_voteblocked
    call WriteString
    jmp _veDone

_veRegisterNew:
    call RegisterInline        ; out: eax=1 success (ebx=new index, edi=new voterID), 0 = failed/cancelled
    push eax
    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey            ; let them read the outcome (esp. their new Voter ID) before VoterMenu clears the screen
    pop eax
    cmp eax, 1
    je _veShowMenu
    jmp _veDone

_veShowMenu:
    call VoterMenu              ; in: ebx=voter registry index, edi=voterID

_veDone:
    popad
    ret
VoterEntry ENDP

; VoterMenu: shown only after a successful login or registration (the "login gate").
; in: ebx = voter registry index, edi = voterID
VoterMenu PROC
    pushad
    call clrscr

    mov eax, brown + (black * 16)
    call SetTextColor
    mov edx, OFFSET banner
    call WriteString

    mov eax, lightGray + (black * 16)
    call SetTextColor
    mov edx, OFFSET voter_menu_hdr
    call WriteString

    mov eax, lightCyan + (black * 16)
    call SetTextColor
    mov edx, OFFSET voter_opt_cast
    call WriteString
    mov edx, OFFSET voter_opt_back
    call WriteString

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET voter_prompt
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor

    call ReadChar
    call WriteChar

    cmp al, '1'
    jne _vmDone
    call CastVoteFlow          ; in: ebx=voter registry index, edi=voterID (still live)

_vmDone:
    popad
    ret
VoterMenu ENDP

; CastVoteFlow: shows the candidate list and casts a vote for the given voter.
; in: ebx = voter registry index, edi = voterID (used for the audit log)
CastVoteFlow PROC
    pushad
    call clrscr

    mov eax, brown + (black * 16)
    call SetTextColor
    mov edx, OFFSET banner
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET menu_hdr
    call WriteString

    mov eax, lightCyan + (black * 16)
    call SetTextColor
    call DisplayCandidateOptions

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET prompt
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor

    call ReadChar
    call WriteChar

    cmp al, '0'
    jb _cvfBadCand
    cmp al, '9'
    ja _cvfBadCand

    sub al, '0'
    movzx eax, al
    mov ecx, candidateCount
    cmp eax, 1
    jl _cvfBadCand
    cmp eax, ecx
    jg _cvfBadCand

    ; Valid candidate — cast vote
    ; eax = 1-based candidate index
    mov voterVotedFor[ebx], al   ; mark voter (low byte of eax = candidate index)
    dec eax                      ; 0-based for votes array
    mov esi, eax
    inc votes[esi*4]

    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_voteok
    call WriteString

    call SaveVoters                 ; edi=voterID, esi=0-based candidate index still live
    call SaveCandidates
    call AppendAuditLog
    jmp _cvfDone

_cvfBadCand:
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_invalid
    call WriteString

_cvfDone:
    popad
    ret
CastVoteFlow ENDP

; ReadVoterID
; Returns eax = parsed number, or 0 if Enter pressed with no input
ReadVoterID PROC
    pushad
    xor ebx, ebx
    xor ecx, ecx

_rvidLoop:
    call ReadChar

    cmp al, 0Dh   ; Enter
    je _finish

    cmp al, 08h   ; Backspace
    jne _digit

    cmp ecx, 0   ; nothing typed yet
    je _rvidLoop

    dec ecx

    mov eax, ebx   ; drop the last digit: ebx = ebx / 10
    mov edx, 0
    mov esi, 10
    div esi
    mov ebx, eax

    mov al, 08h
    call WriteChar
    mov al, ' '
    call WriteChar
    mov al, 08h
    call WriteChar

    jmp _rvidLoop

_digit:
    cmp al, '0'
    jb _rvidLoop
    cmp al, '9'
    ja _rvidLoop

    call WriteChar
    sub al, '0'
    movzx eax, al
    push eax

    mov eax, ebx   ; ebx = ebx * 10 + digit
    mov edx, 0
    mov esi, 10
    imul esi
    mov ebx, eax

    pop eax
    add ebx, eax
    inc ecx

    jmp _rvidLoop

_finish:
    call crlf
    cmp ecx, 0
    je _noInput
    mov eax, ebx
    mov [esp + 28], eax   ; overwrite eax's slot in the pushad frame so popad restores it as our return value
    popad
    ret

_noInput:
    mov eax, 0
    mov [esp + 28], eax
    popad
    ret
ReadVoterID ENDP

; FindVoterIndex
; in:  edi = voterID
; out: eax = index (0-based) or -1 if not found
FindVoterIndex PROC uses ecx ebx
    mov ecx, voterCount
    xor ebx, ebx
    cmp ecx, 0
    je _nf
_fvLoop:
    mov eax, voterIDs[ebx*4]
    cmp eax, edi
    je _found
    inc ebx
    loop _fvLoop
_nf:
    mov eax, -1
    jmp _out
_found:
    mov eax, ebx
_out:
    ret
FindVoterIndex ENDP

; DisplayCandidateOptions: prints [1] Name ... for all candidates
DisplayCandidateOptions PROC
    pushad
    mov ecx, candidateCount
    cmp ecx, 0
    je _done
    xor ebx, ebx
_loop:
    mov eax, lightCyan + (black * 16)
    call SetTextColor
    mov al, ' '
    call WriteChar
    mov al, ' '
    call WriteChar
    mov al, '['
    call WriteChar
    mov eax, ebx
    inc eax         ; 1-based for display
    call WriteDec
    mov al, ']'
    call WriteChar
    mov al, ' '
    call WriteChar
    mov al, ' '
    call WriteChar

    mov eax, lightCyan + (black * 16)
    call SetTextColor
    lea edx, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edx, eax
    call WriteString
    call crlf

    inc ebx
    loop _loop
_done:
    popad
    ret
DisplayCandidateOptions ENDP

; RegisterInline: registration steps only (uniID -> dup check -> name -> assign ID),
; called from VoterEntry when it gets empty input at the Voter ID prompt.
; Does NOT clear the screen or wait for a keypress itself - the caller (VoterEntry)
; already drew the banner and decides when to pause, since it also needs to
; show the newly assigned Voter ID before anything clears the screen.
; out: eax = 1 on success (ebx = new registry index, edi = new voterID), eax = 0 otherwise.
RegisterInline PROC
    push ecx
    push edx
    push esi

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET reg_hdr
    call WriteString
    mov edx, OFFSET msg_uniid_prompt
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET regUniIDBuf
    mov ecx, UNI_ID_LEN
    call ReadString

    mov al, regUniIDBuf
    cmp al, 0
    jne _riCheckDup

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_invalid
    call WriteString
    jmp _riFail

_riCheckDup:
    mov ecx, voterCount
    xor ebx, ebx
    cmp ecx, 0
    je _riNoDup
_riDupScan:
    mov esi, OFFSET regUniIDBuf
    lea edi, voterUniID
    mov eax, ebx
    imul eax, UNI_ID_LEN
    add edi, eax
    call StrCompare
    je _riFoundDup
    inc ebx
    loop _riDupScan
    jmp _riNoDup

_riFoundDup:
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_already_reg
    call WriteString
    mov eax, voterIDs[ebx*4]
    call WriteDec
    call crlf
    jmp _riFail

_riNoDup:
    mov eax, voterCount
    cmp eax, MAX_VOTERS
    jb _riCanReg

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_voter_full
    call WriteString
    jmp _riFail

_riCanReg:
    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_enter_name
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor

    mov ebx, voterCount              ; ebx = new registry slot index
    lea edi, voterNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edi, eax
    mov edx, edi
    mov ecx, NAME_LEN
    call ReadString

    lea edi, voterUniID
    mov eax, ebx
    imul eax, UNI_ID_LEN
    add edi, eax
    mov edx, OFFSET regUniIDBuf
    mov ecx, UNI_ID_LEN
    call CopyZStringToFixed

    mov eax, nextVoterID
    mov voterIDs[ebx*4], eax
    mov voterVotedFor[ebx], 0
    inc nextVoterID
    inc voterCount

    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_reg_success
    call WriteString
    mov eax, voterIDs[ebx*4]
    call WriteDec
    mov edx, OFFSET msg_remember
    call WriteString

    call SaveVoters

    mov edi, voterIDs[ebx*4]     ; edi = new voterID (out param)
    mov eax, 1                   ; success
    jmp _riDone

_riFail:
    xor eax, eax                 ; failure

_riDone:
    pop esi
    pop edx
    pop ecx
    ret
RegisterInline ENDP

;-------------------------------------------------------------------------------------------------------- BELOW IS AREEJ'S PART  
AdminPanel PROC
    call Clrscr

    mov eax, brown + (black * 16)
    call SetTextColor
    mov edx, OFFSET admin_hdr
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    cmp admin_locked, 1
    jne @F
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET pass_locked_msg
    call WriteString
    mov eax, 1500
    call Delay
    ret
@@:
    mov eax, yellow + (black * 16)
    call SetTextColor

    mov edx, OFFSET pass_prompt
    call WriteString

    mov edx, OFFSET pass_input
    mov ecx, SIZEOF pass_input
    call ReadPasswordMasked

    mov esi, OFFSET pass_input
    mov edi, OFFSET admin_pass
    call StrCompare

    jne WrongPass       ;zf = 0 (when not equal)

    mov admin_failCount, 0
    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET pass_ok
    call WriteString

    call AdminMenu
    ret

WrongPass:
    inc admin_failCount

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET pass_fail
    call WriteString

    ; Show remaining attempts in red
    mov edx, OFFSET attempts_left_msg
    call WriteString
    mov eax, ADMIN_MAX_TRIES
    sub eax, admin_failCount
    call WriteDec
    call crlf

    cmp admin_failCount, ADMIN_MAX_TRIES
    jl _DelayAndReturn
    mov admin_locked, 1                     ;lock admin account after too many failed attempts
    mov edx, OFFSET pass_locked_msg
    call WriteString

_DelayAndReturn:
    mov eax, 1500
    call Delay
    ret

AdminPanel ENDP

; ReadPasswordMasked
; in:  edx -> buffer, ecx -> buffer size
ReadPasswordMasked PROC
    pushad
    mov esi, edx
    xor ebx, ebx
    dec ecx            ; reserve 1 slot for the null terminator
_rpLoop:
    call ReadChar
    cmp al, 0Dh
    je _finish
    cmp al, 08h   ; backspace
    jne _regular

    cmp ebx, 0    ; nothing typed
    je _rpLoop
    dec ebx
    dec esi
    mov BYTE PTR [esi], 0
    mov al, 08h
    call WriteChar
    mov al, ' '
    call WriteChar
    mov al, 08h
    call WriteChar
    jmp _rpLoop

_regular:
    cmp ebx, ecx   ; already at max length?
    jae _rpLoop
    mov [esi], al
    inc esi
    inc ebx
    mov al, '*'
    call WriteChar
    jmp _rpLoop

_finish:
    mov BYTE PTR [esi], 0
    call crlf
    popad
    ret
ReadPasswordMasked ENDP

; StrCompare: in esi/edi = two 0-terminated strings. ZF set if equal, clear otherwise.
StrCompare PROC
StrCmpLoop:
    mov al, [esi]
    mov bl, [edi]

    cmp al, bl
    jne NotEqual

    cmp al, 0
    je  Equal

    inc esi
    inc edi
    jmp StrCmpLoop

Equal:
    ret     ;zf = 1

NotEqual:
    ret     ;zf = 0

StrCompare ENDP

AdminMenu PROC
AdminMenuLoop:
    call Clrscr

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET admin_hdr
    call WriteString

    mov eax, lightCyan + (black * 16)
    call SetTextColor

    mov edx, OFFSET adm_opt1
    call WriteString
    mov edx, OFFSET adm_opt2
    call WriteString
    mov edx, OFFSET adm_opt3
    call WriteString
    mov edx, OFFSET adm_opt4
    call WriteString
    mov edx, OFFSET adm_opt5
    call WriteString
    mov edx, OFFSET adm_opt6
    call WriteString
    mov edx, OFFSET adm_opt7
    call WriteString

    mov eax, yellow + (black * 16)
    call SetTextColor

    mov edx, OFFSET adm_prompt
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor

    call ReadChar
    call WriteChar

    cmp al, '1'
    je ShowResults
    cmp al, '2'
    je ResetVotes
    cmp al, '3'
    je AddCandidate
    cmp al, '4'
    je DeleteCandidate
    cmp al, '5'
    je ExportResults
    cmp al, '6'
    je FullReset
    cmp al, '7'
    je ExitAdmin

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_admerr
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey
    jmp AdminMenuLoop

ShowResults:
    call DisplayResults
    jmp AdminMenuLoop

ResetVotes:
    call ResetAllElectionData

    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_reset
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey
    jmp AdminMenuLoop

AddCandidate:
    call AdminAddCandidate
    jmp AdminMenuLoop

DeleteCandidate:
    call AdminDeleteCandidate
    jmp AdminMenuLoop

ExportResults:
    call ExportResultsToFile

    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_exported
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey
    jmp AdminMenuLoop

FullReset:
    call FullResetElection
    jmp AdminMenuLoop

ExitAdmin:
    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_exit
    call WriteString

    mov eax, 800
    call Delay
    ret
AdminMenu ENDP

DisplayResults PROC
    call Clrscr

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET res_hdr
    call WriteString
    
    call DisplayResultsDynamic

    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET res_total
    call WriteString
    
    call GetTotalVotes
    call WriteDec
    call crlf

    call DisplayWinner
    call ExportResultsToFile

    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey
    ; Push all content off screen so Clrscr starts from a truly blank console
    mov ecx, 30

_blankLines:
    call crlf
    loop _blankLines
    call Clrscr
    ret

DisplayResults ENDP

; DisplayResultsDynamic: prints each candidate + votes + voter IDs
DisplayResultsDynamic PROC
    pushad
    mov ecx, candidateCount
    xor ebx, ebx            ;ebx stores current candidate index 
    cmp ecx, 0
    je _done
_drLoop:
    ; Candidate name and vote count
    mov eax, lightCyan + (black * 16)
    call SetTextColor
    mov edx, OFFSET res_cand
    call WriteString
    lea edx, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edx, eax
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    mov al, ' '
    call WriteChar
    mov al, '('
    call WriteChar
    mov eax, votes[ebx*4]
    call WriteDec
    mov al, ' '
    call WriteChar
    mov al, 'v'
    call WriteChar
    mov al, 't'
    call WriteChar
    mov al, 's'
    call WriteChar
    mov al, ')'
    call WriteChar
    call crlf

    ; Voted by line
    mov edx, OFFSET res_voters_lbl
    call WriteString

    push ebx
    mov esi, 0                  ;esi = voter index for scanning voters who voted for this candidate
    mov edi, 0                  ;edi = flag for whether to print comma before next voter ID
    mov edx, voterCount
    mov ecx, ebx
    inc ecx                    ; ecx = candidate number (1-based)

_voterScanLoop:
    cmp esi, edx
    jge _voterScanDone
    movzx eax, voterVotedFor[esi]
    cmp eax, ecx
    jne _nextVoter

    cmp edi, 0
    je _noComma
    push edx
    push ecx
    mov edx, OFFSET msg_comma
    call WriteString
    pop ecx
    pop edx
_noComma:
    push edx
    push ecx
    mov eax, voterIDs[esi*4]
    call WriteDec
    pop ecx
    pop edx
    inc edi

_nextVoter:
    inc esi
    jmp _voterScanLoop

_voterScanDone:
    cmp edi, 0
    jne _hasVoters
    push edx
    mov edx, OFFSET res_no_voters
    call WriteString
    pop edx
_hasVoters:
    call crlf

    ; Blank line between candidates
    call crlf

    pop ebx
    inc ebx                                 ;next candidate index
    mov ecx, candidateCount
    cmp ebx, ecx
    jl _drLoop
_done:
    popad
    ret
DisplayResultsDynamic ENDP

; GetTotalVotes: returns eax = sum of all votes
GetTotalVotes PROC uses ecx ebx
    xor eax, eax
    mov ecx, candidateCount
    xor ebx, ebx
    cmp ecx, 0
    je _gtOut
_gtLoop:
    add eax, votes[ebx*4]
    inc ebx
    loop _gtLoop
_gtOut:
    ret
GetTotalVotes ENDP

; DisplayWinner: finds highest vote count, prints winner or tie
DisplayWinner PROC
    pushad

    mov ecx, candidateCount
    cmp ecx, 0
    je _wdone
    xor ebx, ebx
    mov eax, votes[0]
    mov esi, eax               ; esi = maxVotes (first candidate's votes as initial max)

_findMaxLoop:
    mov eax, votes[ebx*4]
    cmp eax, esi
    jle _nextMax
    mov esi, eax               ;new max found, update esi

_nextMax:
    inc ebx
    cmp ebx, ecx
    jl _findMaxLoop

    cmp esi, 0
    je _noVotesCast

    ; Count tied candidates
    xor ebx, ebx
    xor edi, edi

_countTieLoop:
    mov eax, votes[ebx*4]
    cmp eax, esi
    jne _nextTie
    inc edi

_nextTie:
    inc ebx
    cmp ebx, ecx
    jl _countTieLoop

    ; Winner/Tie divider
    mov eax, yellow + (black * 16)
    call SetTextColor

    cmp edi, 1
    jne _printTie

    ; Single winner
    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET res_winner
    call WriteString

    xor ebx, ebx

_findWinner:
    mov eax, votes[ebx*4]
    cmp eax, esi
    je _printWinnerName
    inc ebx
    jmp _findWinner

_printWinnerName:
    lea edx, candidateNames
    mov eax, ebx                ;ebx = winner candidate index
    imul eax, NAME_LEN
    add edx, eax
    call WriteString

    mov al, ' '
    call WriteChar
    mov al, '('
    call WriteChar
    mov eax, esi
    call WriteDec
    mov al, ' '
    call WriteChar
    mov al, 'v'
    call WriteChar
    mov al, 'o'
    call WriteChar
    mov al, 't'
    call WriteChar
    mov al, 'e'
    call WriteChar
    mov al, 's'
    call WriteChar
    mov al, ')'
    call WriteChar
    call crlf
    jmp _wdone

_printTie:
    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET res_tie
    call WriteString

    xor ebx, ebx
    xor edi, edi

_printTieLoop:
    mov ecx, candidateCount
    cmp ebx, ecx
    jge _tieDone

    mov eax, votes[ebx*4]
    cmp eax, esi
    jne _nextTiePrint

    cmp edi, 0
    je _noTieComma

    push ebx
    mov edx, OFFSET msg_comma
    call WriteString
    pop ebx

_noTieComma:
    lea edx, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edx, eax
    call WriteString
    inc edi

_nextTiePrint:
    inc ebx
    jmp _printTieLoop

_tieDone:
    mov al, ' '
    call WriteChar
    mov al, '('
    call WriteChar
    mov eax, esi
    call WriteDec
    mov al, ' '
    call WriteChar
    mov al, 'e'
    call WriteChar
    mov al, 'a'
    call WriteChar
    mov al, 'c'
    call WriteChar
    mov al, 'h'
    call WriteChar
    mov al, ')'
    call WriteChar
    call crlf
    jmp _wdone

_noVotesCast:
    mov eax, yellow + (black * 16)
    call SetTextColor
 
_wdone:
    mov eax, white + (black * 16)
    call SetTextColor
    popad
    ret
DisplayWinner ENDP

;----------------------------------------------------------------
; Buffer-based text builders. WriteString/WriteDec/WriteChar only ever
; target the console, so results.txt / audit_log.txt content is built up
; in a memory buffer first (via a shared cursor, outCursor) and flushed
; to disk with a single WriteBlock call.
;----------------------------------------------------------------

; BufWriteChar: in al = character. Appends to [outCursor], advances outCursor.
BufWriteChar PROC
    push edi
    mov edi, outCursor
    mov [edi], al
    inc edi
    mov outCursor, edi
    pop edi
    ret
BufWriteChar ENDP

; BufWriteStr: in edx -> 0-terminated string. Appends (without the null) to [outCursor].
BufWriteStr PROC
    pushad
    mov esi, edx
    mov edi, outCursor
_bwsLoop:
    mov al, [esi]
    test al, al
    je _bwsDone
    mov [edi], al
    inc esi
    inc edi
    jmp _bwsLoop
_bwsDone:
    mov outCursor, edi
    popad
    ret
BufWriteStr ENDP

; BufWriteDec: in eax = unsigned number. Appends decimal digits to [outCursor].
; (Same digit-reversal idea as ReadVoterID's div loop, just building output
; instead of consuming input.)
BufWriteDec PROC
    pushad
    mov ebx, 10
    xor ecx, ecx
    cmp eax, 0
    jne _bwdLoop
    push eax
    inc ecx
    jmp _bwdEmit
_bwdLoop:
    cmp eax, 0
    je _bwdEmit
    xor edx, edx
    div ebx
    push edx
    inc ecx
    jmp _bwdLoop
_bwdEmit:
    mov edi, outCursor
_bwdEmitLoop:
    pop eax
    add al, '0'
    mov [edi], al
    inc edi
    loop _bwdEmitLoop
    mov outCursor, edi
    popad
    ret
BufWriteDec ENDP

; BufWriteDec2: in eax = number assumed 0-99. Writes exactly 2 zero-padded digits.
BufWriteDec2 PROC
    cmp eax, 10
    jae _bd2NoPad
    push eax
    mov al, '0'
    call BufWriteChar
    pop eax
_bd2NoPad:
    call BufWriteDec
    ret
BufWriteDec2 ENDP

; BuildWinnerText: appends the winner/tie summary to [outCursor].
; Mirrors DisplayWinner's max-finding logic, in buffer form.
BuildWinnerText PROC
    mov ecx, candidateCount
    cmp ecx, 0
    je _bwtDone
    xor ebx, ebx
    mov eax, votes[0]
    mov esi, eax

_bwtFindMax:
    mov eax, votes[ebx*4]
    cmp eax, esi
    jle _bwtNextMax
    mov esi, eax
_bwtNextMax:
    inc ebx
    cmp ebx, ecx
    jl _bwtFindMax

    cmp esi, 0
    je _bwtDone

    xor ebx, ebx
    xor edi, edi
_bwtCountTie:
    mov eax, votes[ebx*4]
    cmp eax, esi
    jne _bwtNextTie
    inc edi
_bwtNextTie:
    inc ebx
    cmp ebx, ecx
    jl _bwtCountTie

    cmp edi, 1
    jne _bwtPrintTie

    mov edx, OFFSET res_winner
    call BufWriteStr

    xor ebx, ebx
_bwtFindWinner:
    mov eax, votes[ebx*4]
    cmp eax, esi
    je _bwtPrintWinnerName
    inc ebx
    jmp _bwtFindWinner

_bwtPrintWinnerName:
    lea edx, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edx, eax
    call BufWriteStr

    mov al, ' '
    call BufWriteChar
    mov al, '('
    call BufWriteChar
    mov eax, esi
    call BufWriteDec
    mov al, ' '
    call BufWriteChar
    mov al, 'v'
    call BufWriteChar
    mov al, 'o'
    call BufWriteChar
    mov al, 't'
    call BufWriteChar
    mov al, 'e'
    call BufWriteChar
    mov al, 's'
    call BufWriteChar
    mov al, ')'
    call BufWriteChar
    mov al, 0Ah
    call BufWriteChar
    jmp _bwtDone

_bwtPrintTie:
    mov edx, OFFSET res_tie
    call BufWriteStr

    xor ebx, ebx
    xor edi, edi
_bwtPrintTieLoop:
    mov ecx, candidateCount
    cmp ebx, ecx
    jge _bwtTieDone

    mov eax, votes[ebx*4]
    cmp eax, esi
    jne _bwtNextTiePrint

    cmp edi, 0
    je _bwtNoTieComma
    push ebx
    mov edx, OFFSET msg_comma
    call BufWriteStr
    pop ebx
_bwtNoTieComma:
    lea edx, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edx, eax
    call BufWriteStr
    inc edi

_bwtNextTiePrint:
    inc ebx
    jmp _bwtPrintTieLoop

_bwtTieDone:
    mov al, ' '
    call BufWriteChar
    mov al, '('
    call BufWriteChar
    mov eax, esi
    call BufWriteDec
    mov al, ' '
    call BufWriteChar
    mov al, 'e'
    call BufWriteChar
    mov al, 'a'
    call BufWriteChar
    mov al, 'c'
    call BufWriteChar
    mov al, 'h'
    call BufWriteChar
    mov al, ')'
    call BufWriteChar
    mov al, 0Ah
    call BufWriteChar

_bwtDone:
    ret
BuildWinnerText ENDP

; BuildResultsText: renders the full results report into resultsBuf.
; out: eax = number of bytes written (length to pass to WriteBlock)
; Deliberately does NOT wrap itself in pushad/popad, since popad would
; overwrite the eax return value on the way out.
BuildResultsText PROC
    mov outCursor, OFFSET resultsBuf

    mov edx, OFFSET res_hdr
    call BufWriteStr

    mov ecx, candidateCount
    xor ebx, ebx
    cmp ecx, 0
    je _brtTotals

_brtLoop:
    mov edx, OFFSET res_cand
    call BufWriteStr
    lea edx, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edx, eax
    call BufWriteStr

    mov al, ' '
    call BufWriteChar
    mov al, '('
    call BufWriteChar
    mov eax, votes[ebx*4]
    call BufWriteDec
    mov al, ' '
    call BufWriteChar
    mov al, 'v'
    call BufWriteChar
    mov al, 't'
    call BufWriteChar
    mov al, 's'
    call BufWriteChar
    mov al, ')'
    call BufWriteChar
    mov al, 0Ah
    call BufWriteChar

    mov edx, OFFSET res_voters_lbl
    call BufWriteStr

    push ebx
    mov esi, 0
    mov edi, 0
    mov edx, voterCount
    mov ecx, ebx
    inc ecx

_brtVoterScan:
    cmp esi, edx
    jge _brtVoterScanDone
    movzx eax, voterVotedFor[esi]
    cmp eax, ecx
    jne _brtNextVoter

    cmp edi, 0
    je _brtNoComma
    push edx
    push ecx
    mov edx, OFFSET msg_comma
    call BufWriteStr
    pop ecx
    pop edx
_brtNoComma:
    push edx
    push ecx
    mov eax, voterIDs[esi*4]
    call BufWriteDec
    pop ecx
    pop edx
    inc edi

_brtNextVoter:
    inc esi
    jmp _brtVoterScan

_brtVoterScanDone:
    cmp edi, 0
    jne _brtHasVoters
    push edx
    mov edx, OFFSET res_no_voters
    call BufWriteStr
    pop edx
_brtHasVoters:
    mov al, 0Ah
    call BufWriteChar
    mov al, 0Ah
    call BufWriteChar

    pop ebx
    inc ebx
    mov ecx, candidateCount
    cmp ebx, ecx
    jl _brtLoop

_brtTotals:
    mov edx, OFFSET res_total
    call BufWriteStr
    call GetTotalVotes
    call BufWriteDec
    mov al, 0Ah
    call BufWriteChar

    mov edx, OFFSET res_voters
    call BufWriteStr
    mov eax, voterCount
    call BufWriteDec
    mov al, 0Ah
    call BufWriteChar

    call BuildWinnerText

    mov eax, outCursor
    sub eax, OFFSET resultsBuf
    ret
BuildResultsText ENDP

; ExportResultsToFile: builds the report and overwrites results.txt with it.
ExportResultsToFile PROC
    pushad
    call BuildResultsText          ; eax = content length
    mov esi, eax                   ; esi preserved across stdcall calls (Win32 convention)

    mov edx, OFFSET ResultsFileName
    call OpenForWrite
    cmp eax, INVALID_HANDLE_VALUE
    je _ertDone
    mov ebx, eax

    mov eax, ebx
    lea edx, resultsBuf
    mov ecx, esi
    call WriteBlock

    mov eax, ebx
    call CloseF
_ertDone:
    popad
    ret
ExportResultsToFile ENDP

; AppendAuditLog: in edi = voterID, esi = 0-based candidate index.
; Appends one timestamped line to audit_log.txt.
AppendAuditLog PROC
    pushad
    invoke GetLocalTime, ADDR sysTime

    mov outCursor, OFFSET lineBuf

    movzx eax, sysTime.wYear
    call BufWriteDec
    mov al, '-'
    call BufWriteChar
    movzx eax, sysTime.wMonth
    call BufWriteDec2
    mov al, '-'
    call BufWriteChar
    movzx eax, sysTime.wDay
    call BufWriteDec2
    mov al, ' '
    call BufWriteChar
    movzx eax, sysTime.wHour
    call BufWriteDec2
    mov al, ':'
    call BufWriteChar
    movzx eax, sysTime.wMinute
    call BufWriteDec2
    mov al, ':'
    call BufWriteChar
    movzx eax, sysTime.wSecond
    call BufWriteDec2

    mov edx, OFFSET msg_audit_voter
    call BufWriteStr
    mov eax, edi
    call BufWriteDec

    mov edx, OFFSET msg_audit_cand
    call BufWriteStr
    lea edx, candidateNames
    mov eax, esi
    imul eax, NAME_LEN
    add edx, eax
    call BufWriteStr

    mov al, 0Ah
    call BufWriteChar

    mov eax, outCursor
    sub eax, OFFSET lineBuf
    mov auditLen, eax

    mov edx, OFFSET AuditFileName
    call OpenForAppend
    cmp eax, INVALID_HANDLE_VALUE
    je _aalDone
    mov ebx, eax

    mov eax, ebx
    lea edx, lineBuf
    mov ecx, auditLen
    call WriteBlock

    mov eax, ebx
    call CloseF
_aalDone:
    popad
    ret
AppendAuditLog ENDP

; ResetAllElectionData
; Clears vote tallies and everyone's voted-flag so a new round can be held.
; Does NOT touch voterCount/voterIDs/voterUniID/voterNames - registered
; voters must stay registered across election rounds now that registration
; requires a university ID lookup instead of auto-registering at vote time.
ResetAllElectionData PROC
    pushad
    call ExportResultsToFile       ; freeze the outgoing round's tally to results.txt before it's cleared
    mov ecx, MAX_CANDS
    lea edi, votes          ;votes is an array of DWORDs, so each element is 4 bytes
    xor eax, eax
_rv:
    mov [edi], eax          ;register indirect addressing mode
    add edi, 4
    loop _rv

    mov ecx, MAX_VOTERS
    lea edi, voterVotedFor  ;voterVotedFor is an array of bytes, so each element is 1 byte
    mov al, 0

_rv2:
    mov [edi], al
    inc edi
    loop _rv2

    call SaveCandidates
    call SaveVoters
    popad
    ret
ResetAllElectionData ENDP

; FullResetElection: destructive "new election" action - wipes the entire
; voter registry (everyone must re-register) and all votes, but leaves the
; candidate list untouched. Requires typing YES to confirm since, unlike
; Reset All Votes, this cannot be undone and loses registrations, not just tallies.
FullResetElection PROC
    pushad
    call Clrscr

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_fullreset_warn
    call WriteString

    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_fullreset_prompt
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET confirmBuf
    mov ecx, SIZEOF confirmBuf
    call ReadString

    mov esi, OFFSET confirmBuf
    mov edi, OFFSET YES_STR
    call StrCompare
    jne _frCancel

    call ExportResultsToFile        ; snapshot the outgoing round before wiping it

    mov ecx, MAX_CANDS
    lea edi, votes
    xor eax, eax
_frVotes:
    mov [edi], eax
    add edi, 4
    loop _frVotes

    mov voterCount, 0
    mov nextVoterID, 1

    mov ecx, MAX_VOTERS * 4
    lea edi, voterIDs
_frIDs:
    mov BYTE PTR [edi], 0
    inc edi
    loop _frIDs

    mov ecx, MAX_VOTERS * UNI_ID_LEN
    lea edi, voterUniID
_frUni:
    mov BYTE PTR [edi], 0
    inc edi
    loop _frUni

    mov ecx, MAX_VOTERS * NAME_LEN
    lea edi, voterNames
_frNames:
    mov BYTE PTR [edi], 0
    inc edi
    loop _frNames

    mov ecx, MAX_VOTERS
    lea edi, voterVotedFor
_frVoted:
    mov BYTE PTR [edi], 0
    inc edi
    loop _frVoted

    call SaveVoters
    call SaveCandidates

    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_fullreset_done
    call WriteString
    jmp _frDone

_frCancel:
    mov eax, lightGray + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_fullreset_cancel
    call WriteString

_frDone:
    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey
    popad
    ret
FullResetElection ENDP

; AdminAddCandidate
AdminAddCandidate PROC
    pushad
    call ExportResultsToFile       ; snapshot current tally to results.txt before the candidate list changes
    call Clrscr
    mov eax, candidateCount
    cmp eax, MAX_CANDS
    jb _canAdd

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_cand_full
    call WriteString
    jmp _out

_canAdd:
    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_enter_name
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor

    mov ebx, candidateCount
    lea edi, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN
    add edi, eax

    mov edx, edi
    mov ecx, NAME_LEN
    call ReadString

    mov al, [edi]
    cmp al, 0
    jne _okName

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_invalid
    call WriteString
    jmp _out

_okName:
    inc candidateCount
    call SaveCandidates
    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_added
    call WriteString

_out:
    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey
    popad
    ret
AdminAddCandidate ENDP

; AdminDeleteCandidate
AdminDeleteCandidate PROC
    pushad
    call ExportResultsToFile       ; snapshot current tally to results.txt before the candidate list changes
    call Clrscr

    mov eax, candidateCount
    cmp eax, 0
    jne _has

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_cand_empty
    call WriteString
    jmp _out

_has:
    call DisplayCandidateOptions
    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET prompt
    call WriteString

    mov eax, white + (black * 16)
    call SetTextColor

    call ReadInt
    mov ecx, candidateCount

    cmp eax, 1
    jl _bad

    cmp eax, ecx
    jg _bad

    dec eax
    mov esi, eax               ; delIndex

    mov ebx, esi

_shiftLoop:
    ; shift each candidate after the deleted one left by one slot
    mov ecx, candidateCount
    dec ecx
    cmp ebx, ecx
    jge _afterShift

    mov edx, ebx
    inc edx
    mov eax, votes[edx*4]           ;shift votes left to overwrite deleted candidate's votes
    mov votes[ebx*4], eax

    lea edi, candidateNames
    mov eax, ebx
    imul eax, NAME_LEN              ;edi = candidateNames[ebx]
    add edi, eax

    lea edx, candidateNames
    mov eax, ebx
    inc eax                         ;edx = candidateNames[ebx+1]
    imul eax, NAME_LEN
    add edx, eax

    push ebx
    push ecx

    mov esi, edx
    mov ecx, NAME_LEN

_byteCopy:
    mov al, [esi]
    mov [edi], al
    inc esi
    inc edi
    loop _byteCopy

    pop ecx
    pop ebx

    inc ebx
    jmp _shiftLoop

_afterShift:
    mov eax, candidateCount
    dec eax
    mov votes[eax*4], 0         ;clear votes for now-unused last slot after shift

    lea edi, candidateNames
    imul eax, NAME_LEN
    add edi, eax
    mov ecx, NAME_LEN
    mov al, 0

_clr:
    mov [edi], al
    inc edi                     ;clear the remaining bytes in the candidate name
    loop _clr

    dec candidateCount
    call SaveCandidates
    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_deleted
    call WriteString
    jmp _out

_bad:
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_invalid
    call WriteString

_out:
    mov eax, white + (black * 16)
    call SetTextColor
    call WaitAnyKey
    popad
    ret

AdminDeleteCandidate ENDP

; WaitAnyKey
WaitAnyKey PROC
    pushad

    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_presskey
    call WriteString

    call ReadChar
    popad
    ret
WaitAnyKey ENDP

END main