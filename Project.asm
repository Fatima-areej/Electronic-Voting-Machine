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
    voterIDs DWORD MAX_VOTERS DUP(0)
    voterVotedFor BYTE MAX_VOTERS DUP(0)

    ; Strings
	banner BYTE "        ELECTRONIC VOTING MACHINE ", 0Ah, 0

    ; Main landing menu
    main_menu_hdr  BYTE 0Ah, "  What would you like to do?", 0Ah, 0
    main_opt_vote  BYTE "  [V]  Cast a Vote", 0Ah, 0
    main_opt_admin BYTE "  [A]  Admin Panel", 0Ah, 0
    main_opt_exit  BYTE "  [X]  Exit Program", 0Ah, 0
    main_prompt    BYTE 0Ah, "  Enter choice (V / A / X): ", 0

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
	res_votes BYTE "  Votes     : ", 0
    res_voters_lbl BYTE "  Voted by  : ", 0
    res_no_voters BYTE "(none)", 0
	res_total BYTE "  Total Votes Cast : ", 0
    res_voters BYTE "  Total Voters     : ", 0
    res_winner BYTE 0Ah, "  WINNER: ", 0
    res_tie BYTE 0Ah, "  TIE between: ", 0
    res_separator BYTE "  ", 0

	adm_opt1 BYTE 0Ah, "  [1]  View Results", 0Ah, 0
	adm_opt2 BYTE "  [2]  Reset All Votes", 0Ah, 0
	adm_opt3 BYTE "  [3]  Add Candidate", 0Ah, 0
    adm_opt4 BYTE "  [4]  Delete Candidate", 0Ah, 0
	adm_opt5 BYTE "  [5]  Exit to Main Menu", 0Ah, 0
	adm_prompt BYTE 0Ah, "  Admin choice: ", 0
	msg_reset BYTE 0Ah, "  All votes have been reset.", 0Ah, 0
	msg_exit BYTE 0Ah, "  Returning to main menu", 0Ah, 0
	msg_admerr BYTE 0Ah, "  Invalid option. Please choose 1-5.", 0Ah, 0
    msg_cand_full BYTE 0Ah, "  Cannot add: candidate list is full.", 0Ah, 0
    msg_cand_empty BYTE 0Ah, "  No candidates to delete.", 0Ah, 0
    msg_enter_name BYTE 0Ah, "  Enter candidate name: ", 0
    msg_deleted BYTE 0Ah, "  Candidate deleted.", 0Ah, 0
    msg_added BYTE 0Ah, "  Candidate added.", 0Ah, 0
    msg_voter_prompt BYTE 0Ah, "  Enter Voter ID (number): ", 0
    msg_voter_full BYTE 0Ah, "  Voter registry is full.", 0Ah, 0
    msg_presskey BYTE 0Ah, "  Press any key to continue", 0
    msg_comma BYTE ", ", 0

    Cand1 BYTE "Alice Johnson",0
    Cand2 BYTE "Bob Williams",0
    Cand3 BYTE "Carol Davis",0

.code
main PROC
    call InitCandidates

VoteLoop:
	call DisplayMainMenu
	call ReadMainChoice       ; eax=1 vote, eax=-1 admin, eax=-2 exit, eax=0 invalid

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
    call HandleVotingSession
    jmp AfterAction

AfterAction:
    mov eax, 1000       ;1000 loop cycles = 1 second delay (ish)
    call Delay
    jmp VoteLoop

main ENDP

;copies initial candidate names from .data (first three hard coded ones) to the runtime-managed candidateNames array
;flat memory -> structured storage 

InitCandidates PROC
    lea edi, candidateNames         ;LEA is Load Effective Address, not dereferencing. We want the address of the start of candidateNames, not its contents.
    mov edx, OFFSET Cand1           ; EDI is destination pointer nd EDX is source pointer 
    call CopyZStringToFixed         ; basically are parameters passed into the CopyZStringToFixed function
    
    lea edi, [candidateNames + NAME_LEN * 1]
    mov edx, OFFSET Cand2
    call CopyZStringToFixed

    lea edi, [candidateNames + NAME_LEN * 2]           ; Indexed Addressing: base + index * size 
    mov edx, OFFSET Cand3
    call CopyZStringToFixed
    ret
InitCandidates ENDP


; in:  edx -> 0-terminated source
;      edi -> destination fixed buffer (NAME_LEN)
CopyZStringToFixed PROC uses esi ecx
    mov esi, edx                ; using ESI as source iterator 
    mov ecx, NAME_LEN
_cpy:
    mov al, [esi]
    mov [edi], al
    inc esi
    inc edi
    dec ecx
    test al, al                 ; performs bitwise AND on al with itself, setting flags based on the value of al (specifically the zero flag if al is 0)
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
; Returns: eax=1 (vote), eax=-1 (admin), eax=-2 (exit), eax=0 (invalid)
ReadMainChoice PROC
    call ReadChar           ;reads keyboard input and stores into al
    call WriteChar          ;echoes the character back on screen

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

; HandleVotingSession
; Step 1: ask voter ID, check for duplicate
; Step 2: if new voter, show candidates and get vote
HandleVotingSession PROC
    pushad

    ;Step 1: Voter ID 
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

    call ReadVoterID          ; returns eax = voterID, or 0 if empty input
    cmp eax, 0
    jne _hasID

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_invalid
    call WriteString
    jmp _sessionDone

_hasID:
    mov edi, eax              ; save voter ID in edi

    call FindVoterIndex       ; in: edi=voterID, out: eax=index or -1
    cmp eax, -1
    jne _knownVoter
    
    ; New voter - register if space available

    mov eax, voterCount
    cmp eax, MAX_VOTERS         ;check for space
    jb _addVoter

    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_voter_full     ; 200 voters full
    call WriteString
    jmp _sessionDone

_addVoter:
    mov ebx, voterCount   ; ebx : voterID index
    mov eax, edi                    ;edi = voterID 
    mov voterIDs[ebx*4], eax       ; DWORD
    mov voterVotedFor[ebx], 0      ; BYTE
    inc voterCount
    mov eax, ebx

_knownVoter:
    mov ebx, eax              ; ebx = voter array index
    mov al, voterVotedFor[ebx]    
    cmp al, 0
    je _canVote

    ; Already voted
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_voteblocked
    call WriteString
    jmp _sessionDone

_canVote:
    ; show candidates only if voter has not already voted and can vote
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
    jb _badCand
    cmp al, '9'
    ja _badCand

    sub al, '0'
    movzx eax, al
    mov ecx, candidateCount
    cmp eax, 1
    jl _badCand
    cmp eax, ecx
    jg _badCand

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
    jmp _sessionDone

_badCand:
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET msg_invalid
    call WriteString

_sessionDone:
    popad
    ret
HandleVotingSession ENDP

; ReadVoterID
; Returns eax = parsed number, or 0 if Enter pressed with no input
; ReadVoterID
; Returns eax = parsed number, or 0 if Enter pressed with no input
ReadVoterID PROC
    pushad
    xor ebx, ebx
    xor ecx, ecx

_rvidLoop:
    call ReadChar

    cmp al, 0Dh   ; 0Dh = ASCII code for Enter key
    je _finish

    cmp al, 08h   ; 08h = ASCII code for Backspace
    jne _digit

; in case backspace entered, below code

    cmp ecx, 0   ; no character entered 
    je _rvidLoop

    dec ecx

; dividend  edx:eax
; quotient : eax

    mov eax, ebx   ; ebx contains number stored so far           
    mov edx, 0
    mov esi, 10
    div esi
    mov ebx, eax  ; last digit removed 

    mov al, 08h      ; Backspace : moves cursor one step LEFT
    call WriteChar
    mov al, ' '      ; Space : overwrites the digit with blank
    call WriteChar
    mov al, 08h      ; Backspace : moves cursor one step LEFT
    call WriteChar

    jmp _rvidLoop

_digit:
    cmp al, '0'
    jb _rvidLoop
    cmp al, '9'
    ja _rvidLoop   ; If user did not enter digit, just ignore and loop back 

    call WriteChar
    sub al, '0'   ; converting into number
    movzx eax, al
    push eax

    mov eax, ebx   ; EBX = number so far, take it as multiplicand   result is edx:eax
    mov edx, 0
    mov esi, 10
    imul esi
    mov ebx, eax

    pop eax
    add ebx, eax
    inc ecx       ; one more digit entered

    jmp _rvidLoop

_finish:
    call crlf
    cmp ecx, 0
    je _noInput
    mov eax, ebx
    mov [esp + 28], eax   ; overwrite it into EAX's saved spot on stack (that contains eax before pushad)
    popad                ;  restores EAX FROM that spot → EAX = our number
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
    cmp ecx, 0    ; voterIDs array empty
    je _nf
_fvLoop:                            ;linear searching algorithm implemented in assembly
    mov eax, voterIDs[ebx*4]        ;base + index * size (4 bytes for DWORD) (scaled index addressing)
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
    mov eax, ebx    ; ebx has candidate number (0-indexed)
    inc eax         ; make it 1-based (1, 2, 3...) to show  
    call WriteDec
    mov al, ']'
    call WriteChar
    mov al, ' '
    call WriteChar
    mov al, ' '
    call WriteChar

    mov eax, lightCyan + (black * 16)
    call SetTextColor
    lea edx, candidateNames    ; get base address of candidateNames
    mov eax, ebx               ; EAX = current index (0-based)
    imul eax, NAME_LEN         ; EAX = index × 32 (each name = 32 bytes)
    add edx, eax               ; EDX = base address + offset(multiple of 32) = address of this name
    call WriteString
    call crlf

    inc ebx   
    loop _loop
_done:
    popad
    ret
DisplayCandidateOptions ENDP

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
    dec ecx            ; ECX-- (reserve 1 slot for null terminator) so it's 9
_rpLoop:
    call ReadChar
    cmp al, 0Dh
    je _finish
    cmp al, 08h   ; backspace 
    jne _regular

    cmp ebx, 0    ; nothing typed 
    je _rpLoop
    dec ebx       
    dec esi      ; move buffer pointer back one step
    mov BYTE PTR [esi], 0  ; ; clear that character from buffer
    mov al, 08h
    call WriteChar
    mov al, ' '
    call WriteChar
    mov al, 08h
    call WriteChar
    jmp _rpLoop                     

_regular:
    cmp ebx, ecx   ; ebx is current characters entered 
    jae _rpLoop
    mov [esi], al  ; al is character entered by user 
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

;esi = source pointer(input string), edi = destination pointer (admin_pass)
;compares two strings and returns zero flag set if equal, not set if not equal. 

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

    ; Summary section
    mov eax, lightGray + (black * 16)
    call SetTextColor
  
    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET res_total
    call WriteString
    
    call GetTotalVotes
    call WriteDec
    call crlf

    call DisplayWinner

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

; ResetAllElectionData
ResetAllElectionData PROC
    pushad
    mov ecx, MAX_CANDS
    lea edi, votes          ;votes is an array of DWORDs, so each element is 4 bytes
    xor eax, eax
_rv:
    mov [edi], eax          ;register indirect addressing mode 
    add edi, 4
    loop _rv

    mov voterCount, 0
    mov ecx, MAX_VOTERS
    lea edi, voterVotedFor  ;voterVotedFor is an array of bytes, so each element is 1 byte
    mov al, 0

_rv2:
    mov [edi], al
    inc edi
    loop _rv2
    popad
    ret
ResetAllElectionData ENDP

; AdminAddCandidate
AdminAddCandidate PROC
    pushad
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
    mov ecx, candidateCount
    dec ecx
    cmp ebx, ecx                    ;shifting starts from deleted candidate index and continues until the end of the list, moving each candidate's votes and name left by one slot to overwrite the deleted candidate's data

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